# Flutter / Provider / Firebase API notes

Models often reproduce old APIs. Check this list before writing, and confirm the installed versions in
`pubspec.lock` when a symbol is unfamiliar. If the analyzer reports a deprecation, fix it in code you write.

## Flutter and Material 3
| Avoid | Use |
|---|---|
| `RaisedButton`, `FlatButton`, `OutlineButton` | `ElevatedButton` / `FilledButton`, `TextButton`, `OutlinedButton` |
| `ElevatedButton.styleFrom(primary: ..., onPrimary: ...)` | `styleFrom(backgroundColor: ..., foregroundColor: ...)` |
| `textTheme.headline6`, `bodyText1`, `subtitle1` | `titleLarge`, `bodyLarge`, `titleMedium` (and the matching new names) |
| `Scaffold.of(context).showSnackBar` | `ScaffoldMessenger.of(context).showSnackBar` |
| `color.withOpacity(x)` (deprecated in recent Flutter) | `color.withValues(alpha: x)` |
| `MaterialStateProperty`, `MaterialState` (renamed in recent Flutter) | `WidgetStateProperty`, `WidgetState` |
| `WillPopScope` | `PopScope` |
| `accentColor`, `primarySwatch`-only theming | `ThemeData(useMaterial3: true, colorSchemeSeed: ...)` |
| `Navigator.pushNamed` with untyped arguments scattered in UI | the route pattern already used in `routes.dart` |

Other Flutter rules:
- Never use `BuildContext` after an `await` without `if (!mounted) return;` (State) or `context.mounted`.
- Dispose every `TextEditingController`, `FocusNode`, and stream subscription.
- Do not call `Provider.of(context)` with listening in callbacks; use `context.read<T>()` there and
  `context.watch<T>()` only inside `build`.
- `ListView.builder` / `ListView.separated` for lists that can grow; plain `ListView(children: ...)` only
  for short fixed lists.
- Don't mutate list or map objects held by a provider from outside it; expose copies or unmodifiable views
  and change state through methods that call `notifyListeners()`.

## Provider
- Providers are created once, at the top (`MultiProvider` in `main.dart` or `app.dart`).
- `ChangeNotifierProvider(create: (_) => X())`, not `.value`, unless the object is created elsewhere.
- Keep UI-only state (a selected chip, a text field) in the widget's `State`, not a provider.

## Cloud Firestore
- Reads and writes go through a service class, not a widget.
- Use `snapshots()` for live data (order status) and `get()` for one-off reads.
- `FieldValue.serverTimestamp()` is null in the first local snapshot of a just-written document. Treat a
  null `Timestamp` as "pending", never call methods on it blindly.
- Transactions (`runTransaction`): do all reads before any write, keep the body free of UI side effects, and
  assume it may run more than once.
- A query that combines `where` on one field with `orderBy` on another, or several `where` clauses with
  ranges, needs a composite index. Do not silently sort client-side to dodge this on large collections;
  mention the needed index as a manual step instead. (Small per-user lists may sort client-side, say so in
  a comment.)
- Prefer `set` / `update` with explicit maps built by the model's `toMap()`.
- Store money as numbers (PHP, two decimals when displayed with `toStringAsFixed(2)`), never as strings.
- Use `GeoPoint` for coordinates and `Timestamp` / `DateTime` for dates; do not store formatted strings.

## Firebase Auth
- Listen with `authStateChanges()`; read the current user from `FirebaseAuth.instance.currentUser`.
- Map `FirebaseAuthException.code` to a readable message instead of showing raw exceptions.
- Deprecated or removed: `fetchSignInMethodsForEmail` (email enumeration), `User.updateEmail` (use
  `verifyBeforeUpdateEmail`). Check the plugin changelog before using less common methods.
- Registration must create a `customer` profile document; never write `role: admin` from client code.

## flutter_map (OpenStreetMap)
- Recent versions use `MapOptions(initialCenter: ..., initialZoom: ...)`, not `center` / `zoom`.
- `TileLayer` needs `urlTemplate` and a `userAgentPackageName`. The public tile server is for light
  development use only.
- Coordinates use `LatLng` from `latlong2`.

## geolocator
- Check `Geolocator.isLocationServiceEnabled()` and permission (`checkPermission`, `requestPermission`)
  before reading a position; handle `denied` and `deniedForever` with a clear message.
- Prefer `LocationSettings(accuracy: ...)` passed to `getCurrentPosition(locationSettings: ...)` over the
  older `desiredAccuracy` parameter.
- Foreground, one-shot location only for Aquera.

## Async and errors
- Wrap service calls in `try` / `catch`, convert failures to user-readable messages in the provider or
  screen, and never swallow errors silently.
- Use `Future<void>` and `async` consistently; no unawaited writes the user is waiting on.