# AquaPulse

## Run the Android app

```powershell
flutter pub get
flutter run
```

The Android Firebase options, including the Realtime Database URL, are in
`lib/firebase_options.dart`. The app reads profile data from
`/users/{Firebase Auth UID}` and requires the user to be signed in.

## Deploy Realtime Database rules

The rules file is connected in `firebase.json`. To deploy it to the configured
Firebase project, sign in to Firebase CLI and run:

```powershell
firebase deploy --only database --project aquapulse-39535
```

The rules allow each authenticated user to read and update only their own
`/users/{uid}` profile. Sensor data under `/current`, `/device`, and `/history`
is readable by authenticated users and writable only by the configured device
identity.
