# Aquera

Aquera is a Flutter app for browsing water-refill products, maintaining a
temporary cart, and placing pickup or delivery orders backed by Firebase
Authentication and Cloud Firestore.

## Requirements

- Flutter and Dart versions allowed by `pubspec.yaml`
- A configured Firebase project with Email/Password Authentication and
  Cloud Firestore enabled
- Android Studio or another Flutter-supported device target
- Firebase CLI for local emulators
- JDK 21 for the Firebase emulators

## Setup

1. Install dependencies:

   ```powershell
   flutter pub get
   ```

2. Configure Firebase for the target platforms using FlutterFire CLI. Do not
   commit private service-account credentials.
3. In Firebase Console, enable Email/Password and Google under
   **Authentication → Sign-in method**.
4. For Android Google sign-in, register the Android app's debug SHA-1 and
   SHA-256 fingerprints in Firebase project settings. For release builds,
   also register the fingerprints for the release signing key. Download the
   refreshed `google-services.json` after configuration and replace the
   Android app's copy. Configure the corresponding OAuth client settings for
   any other target platform.
5. Start the local Auth and Firestore emulators and run the rules tests as
   described in [emulator testing](docs/emulator-testing.md).
6. Start the app:

   ```powershell
   flutter run
   ```

The default customer profile is created as part of email registration. To
provision an administrator, assign `role: admin` to that user's
`users/{uid}` document through a trusted administrative process. Client rules
do not permit role elevation.

Google sign-in creates a customer profile with the Google display name and
email. The customer can add a Philippine phone number and delivery details in
the Profile screen before placing a delivery order.

## Local Firebase emulators

Start Auth and Firestore emulators:

```powershell
firebase emulators:start --only auth,firestore --project demo-aquera
```

In another terminal, run Flutter with emulator connections enabled:

```powershell
flutter run --dart-define=AQUERA_USE_FIREBASE_EMULATORS=true
```

The app connects to ports 9099 (Auth) and 8080 (Firestore). Android emulators
use `10.0.2.2`; other targets use loopback.

To run on a physical Android device, use the development computer's LAN IP as
the emulator host (ensure the device and computer share a network and that the
local firewall allows ports 9099 and 8080):

```powershell
flutter run --dart-define=AQUERA_USE_FIREBASE_EMULATORS=true --dart-define=AQUERA_FIREBASE_EMULATOR_HOST=192.168.1.10
```

Replace `192.168.1.10` with the development computer's actual LAN IP. The
host override is only used when emulator mode is enabled.

## Implemented workflows and limits

The app currently supports customer profiles, product catalog and search,
in-memory cart, pickup/delivery checkout, delivery schedules, customer order
tracking, admin status transitions and audit records, cash confirmation, and
product/schedule administration. Payments are cash-only.

Map pins, refunds, payment claims, and
production deployment are not verified. Android release signing is still
unconfigured but no longer falls back to the debug key: release builds require
a valid local `android/key.properties` and keystore. See
`android/key.properties.example`; never commit the real properties or key.
The Android application ID is `com.example.aquera` and matches its Firebase
Android client configuration; the Android namespace and `MainActivity` package
remain `com.aquera`. The matching Firebase client has an Android OAuth client
entry with one `certificate_hash`, which matches the local debug SHA-1.
`google-services.json` does not verify whether the debug SHA-256 is registered;
confirm that separately in Firebase Console. The project owner reports that
Google is enabled under Firebase Authentication, but sign-in still needs
device verification. Firestore rules and indexes were deployed to staging project
`aquera-d4fa5`; production has not been changed. Release signing fingerprints
and a valid local release keystore are still required. The app is not ready for
production distribution. Do not deploy the Firestore rules to production based
only on local test results.

## Checks

```powershell
flutter analyze
flutter test
firebase emulators:exec --config .\firebase.json --only firestore --project demo-aquera "npm --prefix .\test\firestore test"
```

See [project overview](docs/project-overview.md),
[screen guide](docs/screen-guide.md),
[architecture](docs/system-architecture.md), and
[database design](docs/database-design.md),
[system design and customer test plan](docs/system-design-test-plan.md),
[security boundaries](docs/security.md), and
[emulator testing](docs/emulator-testing.md),
[customer guide](docs/customer-guide.md),
[administrator guide](docs/administrator-guide.md),
[system audit](docs/final-system-audit.md), and
[release readiness](docs/final-release-readiness.md) for implementation
details and current limitations.
"# AquaPulse" 
