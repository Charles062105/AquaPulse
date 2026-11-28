---
name: aquera-feature-builder
description: >-
  Build or modify features in the Aquera Flutter/Firebase app (lib/**/*.dart) while matching its existing
  architecture. Use whenever the user says "add feature", "build screen", "create widget", "wire up Firestore",
  "add a provider/service/model", "implement checkout/orders/products/cart/admin", or asks for code changes
  to any Dart file under lib/, even if they never mention a skill. Inspects the current lib/ structure first,
  extends existing models and services instead of duplicating them, validates the result with
  scripts/validate_dart.py, and reports changed files plus manual steps (build_runner, Firestore rules,
  indexes, pubspec). Do NOT use for general Flutter Q&A, pure UI/styling tweaks, or explaining a bug when no
  code change was requested.
---

# Aquera Feature Builder

Write Dart so a new feature looks like it was always part of Aquera. The usual failures are drift (new
folders, duplicate services, business logic inside widgets) and stale APIs, so inspect before writing and
validate after.

## Workflow

### 1. Inspect first (read-only, no edits yet)
1. Read `references/architecture-checklist.md`.
2. From the project root run `git status --short`, list `lib/` recursively, then open `pubspec.yaml`,
   `lib/main.dart`, and the 2-3 existing files closest to the request (same layer, same domain).
3. Read `references/aquera-domain-rules.md` if the work touches products, cart, orders, payments, delivery
   slots, QR, or user roles.
4. Search `lib/` for an existing model, service, provider, or screen for the same concept before creating one.

### 2. Decide
- **Already exists:** extend it. Make the smallest edit that adds the behavior and keep existing public names
  and signatures. Never overwrite a file to "start clean".
- **Missing:** create it in the existing folder for that layer, copying the pattern of its nearest neighbour.
- **Ambiguous requirement or data model:** stop and ask 1-2 specific questions before writing code. Guessed
  field names, collection names, or roles leak into Firestore data and rules, where they are costly to undo.
- **Needs a new package:** ask first, naming the package and why. Wait for the answer.

State the plan in one line: files to create, files to modify.

### 3. Write
- Layering: screen (UI only) -> provider (state, calls service) -> service (Firebase access) -> model
  (`fromMap` / `toMap`). Totals, validation, and status rules live in provider, service, or model, never in
  `build()` or `onPressed` bodies.
- Match the neighbours: naming, error handling, and how state is read (`context.watch` in `build`,
  `context.read` in callbacks).
- Use current APIs. Before touching Material, Provider, Firebase, maps, or location code, read
  `references/flutter-firebase-api-notes.md`. When unsure of a version, check `pubspec.lock`.
- After an `await`, check `mounted` before using `context`.
- Deliver complete files and complete edits. Every method fully implemented.

### 4. Validate
Run from the project root (PowerShell):

```powershell
python <skill-dir>\scripts\validate_dart.py --root .
```

It checks new or changed files for naming, folder placement, banned patterns, broken or undeclared imports,
unbalanced brackets (truncated code), and runs `flutter analyze` (or `dart analyze`). Fix every finding and
rerun until it prints PASS. If a file is new but unstaged, the script still sees it. Useful flags:
`--files <paths>` to check specific files, `--no-analyze` for a fast pass, `--json` for machine output.
If the analyzer cannot run (for example `flutter pub get` is needed), say so in the report. Never claim a
pass that did not happen.

### 5. Report
Use `references/output-template.md`: a brief summary of created and modified files, then manual steps the
user must do (see "Manual steps" below).

## Never
- Never add packages to `pubspec.yaml` without asking first.
- Never create top-level folders under `lib/` that do not already exist.
- Never modify `firestore.rules`, `firebase.json`, or any `.env` file unless the user asks for that
  change. Put the proposed rule or index in the report as a manual step instead.
- Never leave `// TODO`, `FIXME`, `UnimplementedError`, or truncated code (`// ... rest of code`).
- Never use `print(`; use `debugPrint` or `dart:developer` `log`.
- Never hardcode API keys, tokens, or passwords.
- Never duplicate a model or service that already exists, and never put business logic in a widget.
- Never invent Firestore collection or field names; take them from existing code and the domain rules.

## Manual steps (list in the report, do not perform)
- `dart run build_runner build --delete-conflicting-outputs` when annotations or generated parts changed.
- Firestore rules and composite indexes needed by new queries or writes (give the snippet).
- New packages (after the user approved them) and `flutter pub get`.
- Firebase Console data setup, such as seed documents or admin role assignment.

## Edge cases
- File or model exists but lacks one field or method: add it, update `fromMap`, `toMap`, and every call site.
- User asks for something that contradicts the domain rules (for example a 4th distinct product per order):
  point out the conflict and ask which wins.
- Working tree already has unrelated uncommitted changes: leave them alone and mention them only if they
  block validation.
- Code and docs disagree about the folder layout: follow the code, mention the mismatch once.
- Half-finished code from an earlier session: finish or fix it only if it is in scope; otherwise report it.

## Bundled files
- `references/architecture-checklist.md` - inspection steps, layer rules, naming, where files go.
- `references/aquera-domain-rules.md` - collections, order lifecycle, payment, delivery, QR, roles.
- `references/flutter-firebase-api-notes.md` - current-API pitfalls for Flutter, Provider, Firebase, maps.
- `references/output-template.md` - exact report format.
- `scripts/validate_dart.py` - deterministic checks; run it instead of eyeballing these rules.