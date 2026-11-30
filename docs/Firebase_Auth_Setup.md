# Firebase Auth integration handoff

November 30 update: a two-phase native test passed same-account restoration across process termination and a retained-data integration APK replacement. Both final phases passed, including a forced live token refresh and SDK sign-out, followed by owner-authorized exact-probe deletion with absence confirmed. No passwords/tokens were copied between runs. This does not resolve the manual keyboard retry issue or prove reboot/data-clearing behavior. See Increment_11_Status.md for failed-first harness corrections and precise scope.

November 29 update: an installed Android 17/API 37 integration test passed live registration, sign-out, invalid/valid login, forced token refresh and cleanup. It uses Flutter's test text-input channel. Three live-IME attempts failed to retain the corrected password in the retry field; manual keyboard/autofill behavior remains unresolved, along with restart persistence, Google sign-in and reset delivery. See Increment_10_Status.md for actual failed-first/final evidence and scope.

November 28 update: the account page now supports email registration through RegistrationService and the SDK's createUserWithEmailAndPassword method. It validates new-password length and confirmation, preserves existing sign-in policy, and continues to rely on auth events for Profile identity. The registration form/adapter are verified with explicit local test doubles; installed-device signup/login/persistence and Google sign-in remain open.

November 27 update: email/password activation is deployed to the dedicated project. A guarded live REST smoke check passed password-boundary, account creation, denied/valid login, refresh and deletion checks, with disposable-account cleanup confirmed. No APK login or native persistence claim follows from this REST result. Registration UI, Google provider/flow, real reset delivery and installed-device verification remain open.

The SDK adapter is lib/auth/firebase_account_service.dart. It requires an already initialized FirebaseAuth instance; constructing it does not create a project or enable a provider. Android main now initializes Firebase with a 15-second timeout and injects the adapter. Initialization failure selects the unconfigured service with a visible account-unavailable message. Default constructor injection remains unconfigured for preview tests.

November 26 update: Profile now derives identity from authStateChanges, clears visible identity on stream failure/source replacement, and supports pending/failed sign-out. Unit tests use explicit stubs. Provider activation and real installed-device login, reset and persistence remain unverified; do not count these local tests as cloud evidence.

November 25 update: dedicated project `focusnflow-myles-eziz` is active. FlutterFire registered Android package `com.example.focusnflow`, generated lib/firebase_options.dart and android/app/google-services.json, and added the Google Services Gradle plugin. These are client configuration, not service-account credentials. No runtime initialization, Auth provider activation, Firestore database creation or rule deployment was performed by this setup. No billing account was linked. The steps below remain the full handoff; project creation and Android registration are now complete.

Next steps:

1. Create or select a dedicated FocusNFlow Firebase project using the intended account. Review any actual legal/access prompts and obtain billing authorization before paid services are enabled. Never reuse another assignment's production data.
2. Register the Android app with its final application ID; configure FlutterFire, initialize Firebase before SDK access, and enable email/password authentication. Review generated configuration before committing; never commit service-account credentials or signing keys.
3. Inject FirebaseAccountService into the account flow. Drive Profile and permission-sensitive UI from SDK auth-state changes, including restored sessions and sign-out, rather than a one-time route result. Privileged operations must also be enforced by backend rules.
4. Test sign-in and reset with controlled accounts; verify invalid credentials, throttling/network recovery, relaunch persistence and sign-out. Record real emulator/device and console evidence separately from unit-test doubles.
5. Add registration and Google sign-in as separate owned increments, including provider setup and failure/cancellation checks. Profile CRUD must use the tested private schema; the rules still need deliberate deployment and verification.

Current adapter behavior: trim email, preserve password exactly, validate before SDK calls, require a returned UID, map SDK error codes to safe messages and suppress reset's missing-account response. No SDK exception message is copied into a user-facing AccountFailure. The form's existing generic handler handles unexpected exceptions.

Sources: [Firebase password authentication](https://firebase.google.com/docs/auth/flutter/password-auth), [Flutter Auth setup](https://firebase.google.com/docs/auth/flutter/start), and [managing users](https://firebase.google.com/docs/auth/flutter/manage-users).
