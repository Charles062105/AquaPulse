#!/usr/bin/env python3
"""Validate new or changed Dart files in an Aquera Flutter project.

Checks, all deterministic:
  1. File and folder names are snake_case (new files only).
  2. New files live inside an existing top-level lib/ folder (new files only).
  3. Banned patterns: hardcoded secrets, print(, TODO/FIXME, truncation markers, UnimplementedError.
  4. Imports resolve: relative and package imports exist, packages are declared in pubspec.yaml,
     and `as` / `show` imports are actually used.
  5. Brackets and quotes are balanced (catches truncated code).
  6. `flutter analyze` (or `dart analyze`) reports no errors or warnings on the checked files.

Usage, from the project root:
  python validate_dart.py                      new + modified files according to git
  python validate_dart.py --files lib/a.dart   treat these files as new and check them fully
  python validate_dart.py --all --no-analyze   content checks on every file under lib/

Exit codes: 0 pass, 1 findings, 2 usage or environment error.
"""
from __future__ import annotations

import argparse
import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

NAME_RE = re.compile(r"^[a-z][a-z0-9_]*(\.(g|freezed))?\.dart$")
DIR_RE = re.compile(r"^[a-z][a-z0-9_]*$")
GENERATED_SUFFIXES = (".g.dart", ".freezed.dart")
SECRET_SKIP_FILES = {"firebase_options.dart"}  # generated client config, contains public keys

SECRET_RES = [
    (re.compile(r"AIza[0-9A-Za-z_\-]{35}"), "Google API key"),
    (re.compile(r"-----BEGIN [A-Z ]*PRIVATE KEY-----"), "private key"),
    (re.compile(r"\b(?:sk|pk)_(?:live|test)_[0-9A-Za-z]{16,}"), "payment key"),
    (
        re.compile(
            r"""(?i)\b(?:api[_-]?key|secret|token|password|passwd|private[_-]?key)\b\s*[:=]\s*['"][^'"\s]{8,}['"]"""
        ),
        "hardcoded credential",
    ),
]
PRINT_RE = re.compile(r"(?<![\w.$])print\s*\(")
TODO_RE = re.compile(r"//\s*(?:TODO|FIXME|XXX)\b", re.I)
TRUNC_RE = re.compile(
    r"//\s*\.\.\.|//.*\b(?:rest of (?:the )?(?:code|file|class|widget)|existing code|remaining code|same as (?:before|above))\b",
    re.I,
)
IMPORT_RE = re.compile(r"""^\s*(import|export|part)\s+['"]([^'"]+)['"]([^;]*);""", re.M)


# ---------------------------------------------------------------- helpers
def run(cmd, cwd, timeout=60):
    try:
        return subprocess.run(
            cmd, cwd=str(cwd), capture_output=True, text=True,
            encoding="utf-8", errors="replace", timeout=timeout,
        )
    except (FileNotFoundError, subprocess.TimeoutExpired, OSError):
        return None


def git(root, *args):
    return run(["git", "-c", "core.quotepath=off", *args], root)


def add(findings, path, line, rule, message):
    findings.append({"file": path, "line": line, "rule": rule, "message": message})


# ---------------------------------------------------------------- git
def is_git_repo(root):
    r = git(root, "rev-parse", "--is-inside-work-tree")
    return bool(r and r.returncode == 0)


def has_head(root):
    r = git(root, "rev-parse", "--verify", "-q", "HEAD")
    return bool(r and r.returncode == 0)


def added_lines(root, path):
    r = git(root, "diff", "-U0", "--relative", "HEAD", "--", path)
    lines = set()
    if not r:
        return lines
    for m in re.finditer(r"^@@ -\d+(?:,\d+)? \+(\d+)(?:,(\d+))? @@", r.stdout, re.M):
        start, count = int(m.group(1)), int(m.group(2) if m.group(2) is not None else 1)
        lines.update(range(start, start + count))
    return lines


def git_changes(root):
    """Return (new_files, {modified_file: added_line_numbers}) for .dart files under lib/."""
    new, modified = set(), {}
    others = git(root, "ls-files", "--others", "--exclude-standard", "--", "lib")
    for p in (others.stdout.splitlines() if others else []):
        if p.endswith(".dart"):
            new.add(p)
    if has_head(root):
        diff = git(root, "diff", "--name-status", "--no-renames", "--relative", "HEAD", "--", "lib")
        for line in (diff.stdout.splitlines() if diff else []):
            status, _, path = line.partition("\t")
            if not path.endswith(".dart"):
                continue
            if status == "A":
                new.add(path)
            elif status == "M":
                modified[path] = added_lines(root, path)
    else:
        tracked = git(root, "ls-files", "--", "lib")
        for p in (tracked.stdout.splitlines() if tracked else []):
            if p.endswith(".dart"):
                new.add(p)
    return new, modified


def baseline_dirs(root):
    """Top-level lib/ folders that already exist in the last commit, or None if unknown."""
    if not (is_git_repo(root) and has_head(root)):
        return None
    tree = git(root, "ls-tree", "-r", "--name-only", "HEAD", "--", "lib")
    if not tree:
        return None
    dirs = set()
    for p in tree.stdout.splitlines():
        parts = p.split("/")
        if len(parts) > 2:
            dirs.add(parts[1])
    return dirs


# ---------------------------------------------------------------- pubspec
def read_pubspec(root):
    path = root / "pubspec.yaml"
    if not path.exists():
        return None, None
    name, section, declared = None, None, set()
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        if not line.startswith((" ", "\t")):
            key, _, value = line.partition(":")
            section = key.strip()
            if section == "name":
                name = value.strip().strip("'\"")
            continue
        if section in ("dependencies", "dev_dependencies", "dependency_overrides"):
            m = re.match(r"^  ([A-Za-z0-9_]+)\s*:", line)
            if m:
                declared.add(m.group(1))
    return name, declared


# ---------------------------------------------------------------- checks
def check_name_and_location(path, allowed, allow_root, findings):
    parts = path.split("/")
    if not NAME_RE.match(parts[-1]):
        add(findings, path, 0, "naming", f"file name '{parts[-1]}' must be snake_case (letters, digits, underscores)")
    for d in parts[1:-1]:
        if not DIR_RE.match(d):
            add(findings, path, 0, "naming", f"folder '{d}' must be snake_case")
    if len(parts) == 2:
        if not allow_root:
            add(findings, path, 0, "location", "new files must go in an existing lib/ subfolder, not directly in lib/")
    elif allowed is not None and parts[1] not in allowed:
        add(findings, path, 0, "location",
            f"lib/{parts[1]}/ is not an existing top-level folder (allowed: {', '.join(sorted(allowed))})")


def check_patterns(path, text, only_lines, findings):
    if path.endswith(GENERATED_SUFFIXES):
        return
    skip_secrets = Path(path).name in SECRET_SKIP_FILES
    for no, line in enumerate(text.splitlines(), 1):
        if only_lines is not None and no not in only_lines:
            continue
        is_comment = line.strip().startswith("//")
        if not skip_secrets:
            for rx, label in SECRET_RES:
                if rx.search(line):
                    add(findings, path, no, "hardcoded-secret", f"possible {label}; load it from secure config instead")
                    break
        if not is_comment and PRINT_RE.search(line):
            add(findings, path, no, "banned-print", "use debugPrint() or dart:developer log() instead of print()")
        if TODO_RE.search(line):
            add(findings, path, no, "todo", "TODO/FIXME placeholder; implement it or report it as not done")
        if TRUNC_RE.search(line):
            add(findings, path, no, "truncated-code", "placeholder comment suggests omitted code; write it out in full")
        if not is_comment and "UnimplementedError" in line and "throw" in line:
            add(findings, path, no, "todo", "UnimplementedError placeholder; implement it")


def check_imports(root, path, text, pkg_name, declared, only_lines, findings):
    if path.endswith(GENERATED_SUFFIXES):
        return
    base = (root / path).parent
    for m in IMPORT_RE.finditer(text):
        no = text.count("\n", 0, m.start()) + 1
        if only_lines is not None and no not in only_lines:
            continue
        kind, uri, tail = m.group(1), m.group(2), m.group(3)
        if uri.startswith("dart:"):
            continue
        target = None  # None means "external package, nothing to resolve on disk"
        if uri.startswith("package:"):
            pkg, _, rest = uri[len("package:"):].partition("/")
            if pkg_name and pkg == pkg_name:
                target = root / "lib" / rest
            elif declared is not None and pkg not in declared:
                add(findings, path, no, "undeclared-package",
                    f"package '{pkg}' is not in pubspec.yaml; ask the user before adding packages")
                continue
        else:
            target = (base / uri).resolve()
        if target is not None and not target.exists() and not uri.endswith(GENERATED_SUFFIXES):
            add(findings, path, no, "broken-import", f"{kind} target not found: {uri}")
            continue
        if kind != "import":
            continue
        rest_text = text[: m.start()] + text[m.end():]
        prefix = re.search(r"\bas\s+(\w+)", tail)
        if prefix and not re.search(rf"\b{re.escape(prefix.group(1))}\.", rest_text):
            add(findings, path, no, "unused-import", f"import '{uri}' as {prefix.group(1)} is never used")
        shown = re.search(r"\bshow\s+([\w\s,]+)$", tail.strip())
        if shown:
            for name in [n.strip() for n in shown.group(1).split(",") if n.strip()]:
                if not re.search(rf"\b{re.escape(name)}\b", rest_text):
                    add(findings, path, no, "unused-import", f"'{name}' from '{uri}' is never used")


class _Scanner:
    """Minimal Dart lexer: tracks brackets while skipping comments and string literals."""

    PAIRS = {")": "(", "]": "[", "}": "{"}

    def __init__(self, src):
        self.s, self.i, self.n = src, 0, len(src)
        self.stack, self.err = [], None

    def line(self, idx):
        return self.s.count("\n", 0, idx) + 1

    def code(self, in_interp=False):
        s, base = self.s, len(self.stack)
        while self.i < self.n:
            c, two = s[self.i], s[self.i:self.i + 2]
            if two == "//":
                j = s.find("\n", self.i)
                self.i = self.n if j < 0 else j
            elif two == "/*":
                j = s.find("*/", self.i + 2)
                if j < 0:
                    self.err = (self.line(self.i), "unterminated block comment")
                    return
                self.i = j + 2
            elif c in "'\"":
                self.string()
                if self.err:
                    return
            elif c in "([{":
                self.stack.append((c, self.i))
                self.i += 1
            elif c in ")]}":
                if in_interp and c == "}" and len(self.stack) == base:
                    self.i += 1
                    return
                if not self.stack or self.stack[-1][0] != self.PAIRS[c]:
                    self.err = (self.line(self.i), f"unmatched '{c}'")
                    return
                self.stack.pop()
                self.i += 1
            else:
                self.i += 1

    def string(self):
        s = self.s
        q, start = s[self.i], self.i
        raw = start > 0 and s[start - 1] == "r" and (start < 2 or not (s[start - 2].isalnum() or s[start - 2] == "_"))
        delim = q * 3 if s.startswith(q * 3, start) else q
        self.i += len(delim)
        while self.i < self.n:
            c = s[self.i]
            if c == "\\" and not raw:
                self.i += 2
            elif s.startswith(delim, self.i):
                self.i += len(delim)
                return
            elif len(delim) == 1 and c == "\n":
                self.err = (self.line(start), "unterminated string")
                return
            elif not raw and s.startswith("${", self.i):
                self.i += 2
                self.code(in_interp=True)
                if self.err:
                    return
            else:
                self.i += 1
        self.err = (self.line(start), "unterminated string")


def check_balance(path, text, findings):
    if path.endswith(GENERATED_SUFFIXES):
        return
    sc = _Scanner(text)
    sc.code()
    if sc.err:
        add(findings, path, sc.err[0], "syntax", f"{sc.err[1]} (possible truncated or broken code)")
    elif sc.stack:
        opener, idx = sc.stack[-1]
        add(findings, path, sc.line(idx), "syntax", f"'{opener}' is never closed (possible truncated code)")


def run_analyzer(root, files):
    flutter, dart = shutil.which("flutter"), shutil.which("dart")
    if flutter:
        cmd = [flutter, "analyze", "--no-pub", "--no-fatal-infos", *files]
    elif dart:
        cmd = [dart, "analyze", *files]
    else:
        return None, "neither flutter nor dart found on PATH"
    r = run(cmd, root, timeout=600)
    if r is None:
        return None, "analyzer could not start or timed out"
    return r.returncode, (r.stdout + r.stderr).strip()


# ---------------------------------------------------------------- main
def main():
    ap = argparse.ArgumentParser(description="Validate new or changed Dart files in an Aquera Flutter project.")
    ap.add_argument("--root", default=".", help="project root (folder with pubspec.yaml), default: current dir")
    ap.add_argument("--files", nargs="+", help="check these files as new files (full checks)")
    ap.add_argument("--all", action="store_true", help="content checks on every .dart file under lib/")
    ap.add_argument("--allowed-dirs", nargs="+", help="allowed top-level lib/ folders (default: from git HEAD)")
    ap.add_argument("--allow-root", action="store_true", help="allow new files directly in lib/")
    ap.add_argument("--no-analyze", action="store_true", help="skip flutter/dart analyze")
    ap.add_argument("--json", action="store_true", help="print machine-readable JSON")
    args = ap.parse_args()

    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")

    root = Path(args.root).resolve()
    if not (root / "lib").is_dir():
        print(f"error: {root} has no lib/ folder; pass --root <project root>", file=sys.stderr)
        return 2

    notes, targets = [], {}  # targets: path -> (is_new, only_lines)
    if args.files:
        for f in args.files:
            p = Path(f)
            p = p if p.is_absolute() else root / p
            try:
                rel = p.resolve().relative_to(root).as_posix()
            except ValueError:
                print(f"error: {f} is outside the project root", file=sys.stderr)
                return 2
            targets[rel] = (True, None)
    elif args.all:
        for p in sorted((root / "lib").rglob("*.dart")):
            targets[p.relative_to(root).as_posix()] = (False, None)
    else:
        if not is_git_repo(root):
            print("error: not a git repository; pass --files <paths> or --all", file=sys.stderr)
            return 2
        new, modified = git_changes(root)
        for p in new:
            targets[p] = (True, None)
        for p, lines in modified.items():
            targets[p] = (False, lines)

    allowed = set(args.allowed_dirs) if args.allowed_dirs else baseline_dirs(root)
    if allowed is None and any(is_new for is_new, _ in targets.values()):
        notes.append("folder check skipped: no baseline commit; pass --allowed-dirs models providers screens services")

    pkg_name, declared = read_pubspec(root)
    if declared is None:
        notes.append("pubspec.yaml not found; package checks skipped")

    findings, checked = [], []
    for path in sorted(targets):
        file_path = root / path
        if not file_path.is_file():
            continue
        is_new, only_lines = targets[path]
        text = file_path.read_text(encoding="utf-8", errors="replace")
        checked.append(path)
        if is_new:
            check_name_and_location(path, allowed, args.allow_root, findings)
        check_patterns(path, text, only_lines, findings)
        check_imports(root, path, text, pkg_name, declared, only_lines, findings)
        check_balance(path, text, findings)

    analyzer = {"ran": False, "output": ""}
    analyzer_note = ""
    if args.no_analyze:
        analyzer_note = " (analyzer skipped by --no-analyze)"
    elif checked:
        code, output = run_analyzer(root, checked)
        if code is None:
            notes.append(f"analyzer skipped: {output}")
            analyzer_note = " (analyzer did NOT run)"
        else:
            analyzer = {"ran": True, "output": output}
            if code != 0:
                add(findings, "(analyzer)", 0, "analyzer", "flutter/dart analyze reported problems (see output below)")

    ok = not findings
    if args.json:
        print(json.dumps({"ok": ok, "checked": checked, "findings": findings,
                          "notes": notes, "analyzer": analyzer}, indent=2))
        return 0 if ok else 1

    if not checked:
        print("No new or modified .dart files under lib/ to check.")
        return 0
    print(f"Checked {len(checked)} file(s):")
    for p in checked:
        print(f"  {p}")
    for n in notes:
        print(f"note: {n}")
    for f in findings:
        where = f"{f['file']}:{f['line']}" if f["line"] else f["file"]
        print(f"FAIL {where} [{f['rule']}] {f['message']}")
    if analyzer["ran"] and analyzer["output"] and any(f["rule"] == "analyzer" for f in findings):
        print("--- analyzer output ---")
        print(analyzer["output"])
    print(f"PASS{analyzer_note}" if ok else f"FAILED: {len(findings)} finding(s)")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())