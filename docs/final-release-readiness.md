# Final release readiness

**Assessment date:** 2026-11-25  
**Decision: NOT READY for production distribution.**

Local development checks pass, but production configuration and physical
device behavior are unverified. Android release signing is not configured for
release use.

## Readiness checklist

| Check | Status | Evidence / next action |
|---|---|---|
| Flutter static analysis | Verified | `flutter analyze` passed on 2026-11-25 |
| Flutter unit/widget tests | Verified | `flutter test`: 66 passed on 2026-11-25 |
| Firestore rules tests | Verified locally | 17 tests passed against the Firestore emulator on 2026-11-25 |
| Android debug build | Verified | `flutter build apk --debug` succeeded |
| Android package identity | Verified locally | Application ID and matching Firebase Android config use `com.example.aquera`; namespace and `MainActivity` remain `com.aquera` |
| Android release signing | Blocked | Release build check found no `android/key.properties` or keystore in the workspace; no debug-key fallback is used |
| Product image permission and upload | Not verified | Test consent, system photo-picker selection, cancellation, and upload on a physical device |
| Production Firebase settings | Not verified | Confirm the intended project, enabled auth providers, Firestore, and app registrations with the project owner |
| Google sign-in configuration | Partially verified | Debug SHA-1/SHA-256 fingerprints are registered and the refreshed config contains an Android OAuth client for `com.example.aquera`; the project owner reports Google is enabled. Device sign-in and release fingerprints remain outstanding |
| Rules and indexes deployment | Staging deployed | Local 17-test rules suite passed; rules compiled and rules/indexes deployed to staging project `aquera-d4fa5` on 2026-11-25. Production remains unchanged |
| Production administrator | Reported, not independently verified | Project owner reports provisioning; verify account access before smoke testing, never grant roles through the app |
| Production smoke test | Not run | Exercise registration, ordering, delivery slot reservation, admin status updates, and cash confirmation in a controlled environment |
| Maps, claims, refunds | Not implemented | Excluded from this release; do not advertise as available |

## Required before release

1. Provide a protected release keystore and local `android/key.properties`
   based on `android/key.properties.example`. Register the release key's
   fingerprints for the `com.example.aquera` Android app and refresh
   `google-services.json`. Verify Google sign-in is enabled in Firebase
   Authentication; the debug fingerprints and Android OAuth client are
   already configured.
2. Verify the staging rules/indexes with application smoke tests. Review the
   intended production project and obtain explicit authorization before any
   production deployment.
3. Test the release build on physical Android devices, including the product
   photo-selection consent flow and image upload.
4. Provision and verify the production administrator through a trusted
   process; confirm no customer can elevate their role.
5. Run the production smoke test and record results before distribution.

The current local test results do not authorize a production deployment.
Production deployment, release signing credentials, and Firebase project
changes require project-owner approval. Release builds now fail safely until
the protected signing properties and keystore are installed locally.
