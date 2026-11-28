# Emulator testing

The local Firestore rules suite uses Firebase's rules unit testing library and
the Firestore emulator. It covers profile ownership and role protection,
admin-only product writes and denied deletion, price-checked order creation,
customer order ownership, immutable status and admin-action records, catch-all
denial, audited delivery completion, cash-payment audit, slot
increments linked to new orders and reservations, restricted slot metadata
updates, linked cancellation history, and the distinction between pre- and
post-dispatch cancellation.

Install the JavaScript test dependencies once:

```powershell
npm install --prefix .\test\firestore
```

Run the suite from the repository root:

```powershell
firebase emulators:exec --config .\firebase.json --only firestore --project demo-aquera "npm --prefix .\test\firestore test"
```

The emulator uses a demo project ID and does not access production Firebase.
The test suite seeds trusted admin records only through the rules testing
library's disabled-rules context; the client cannot create or elevate an
admin account.

These tests do not exercise physical-device photo selection, refunds, maps,
all malformed order payloads, or deployed Firebase configuration. Passing
emulator tests
does not authorize production deployment.

## Seed sample products

For development only, start the Auth and Firestore emulators in one terminal:

```powershell
firebase emulators:start --only auth,firestore --project demo-aquera
```

In another terminal, seed the 5-gallon, 1-gallon, and 500 mL purified-water
sample products with illustrative Unsplash image URLs:

```powershell
npm --prefix .\test\firestore run seed:samples
```

The seed writes only to the Firestore emulator at `127.0.0.1:8080`; it never
connects to the configured Firebase project. The images are remote illustrative
URLs and do not require Cloudinary. Sample prices are PHP 30/10/5 per refill
and PHP 170/55/10 per new-container add-on for the 5-gallon, 1-gallon, and
500 mL products. The add-on excludes the first refill, matching the package
prices you provided. The seeded products are available in the emulator catalog.
To run the app against the emulators, use:

```powershell
flutter run --dart-define=AQUERA_USE_FIREBASE_EMULATORS=true
```

Android debug builds permit the local emulator's HTTP traffic; this setting is
not included in profile or release builds.

The emulator data is temporary and can be recreated by running the seed again.
