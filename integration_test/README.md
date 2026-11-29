# Opted-in native authentication check

Use a dedicated Android emulator with no existing FocusNFlow session. Run:

`flutter test integration_test/auth_device_test.dart -d emulator-5554 --dart-define=LIVE_AUTH_DEVICE=true`

This contacts the real focusnflow-myles-eziz project. The test is skipped without the explicit opt-in. It verifies the configured project and refuses to replace an existing account session. It creates a random fictional @example.invalid account using an in-memory random password, operates the actual Flutter form/native Firebase SDK, verifies wrong-password denial and valid login to the same UID, forces an ID-token refresh, then deletes only that generated account and signs out in a finally block. It does not send email or print/store credentials.

The test registers Flutter's test text-input channel to fill fields deterministically. The APK, form validation/buttons and Firebase SDK/network are real; the operating-system keyboard is not under test. Earlier runs with the live IME failed to retain the replacement password after an error. Manual keyboard/autofill behavior after failed login remains an open verification item; the passing simulated-input run does not resolve that question.

A native passing result is distinct from the unit test doubles and the REST smoke script. This test does not verify app-process restart, device reboot, app-data clearing, Google sign-in or reset delivery. Those require their own evidence. If native/network failure prevents account creation response or cleanup, stop and investigate private test logs rather than broadly deleting accounts or claiming cleanup succeeded.

Do not wipe emulator data to make the existing-session guard pass. Use a dedicated signed-out installation. Keep test logs, screenshots and any private troubleshooting records under ignored preview-qa.
