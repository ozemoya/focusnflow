# Opted-in native authentication check

For the separate no-billing app entry-point test, see [No_Billing_Demo.md](../docs/No_Billing_Demo.md). It uses `demo-focusnflow`, fictional local accounts, and `USE_FIREBASE_EMULATORS=true`; it does not test live Google authentication or cloud push delivery.

Use a dedicated Android emulator with no existing FocusNFlow session. Run:

`flutter test integration_test/auth_device_test.dart -d emulator-5554 --dart-define=LIVE_AUTH_DEVICE=true`

This contacts the real focusnflow-myles-eziz project. The test is skipped without the explicit opt-in. It verifies the configured project and refuses to replace an existing account session. It creates a random fictional @example.invalid account using an in-memory random password, operates the actual Flutter form/native Firebase SDK, verifies wrong-password denial and valid login to the same UID, forces an ID-token refresh, then deletes only that generated account and signs out in a finally block. It does not send email or print/store credentials.

The test registers Flutter's test text-input channel to fill fields deterministically. The APK, form validation/buttons and Firebase SDK/network are real; the operating-system keyboard is not under test. Earlier runs with the live IME failed to retain the replacement password after an error. Manual keyboard/autofill behavior after failed login remains an open verification item; the passing simulated-input run does not resolve that question.

A native passing result is distinct from the unit test doubles and the REST smoke script. This test does not verify app-process restart, device reboot, app-data clearing, Google sign-in or reset delivery. Those require their own evidence. If native/network failure prevents account creation response or cleanup, stop and investigate private test logs rather than broadly deleting accounts or claiming cleanup succeeded.

Do not wipe emulator data to make the existing-session guard pass. Use a dedicated signed-out installation. Keep test logs, screenshots and any private troubleshooting records under ignored preview-qa.

## Two-phase process restart check

Use the same dedicated emulator and run auth_restart_test.dart twice with `--no-uninstall` and `--dart-define=LIVE_AUTH_DEVICE=true`. Set `--dart-define=AUTH_RESTART_PHASE=seed` for the first run, then force-stop only com.example.focusnflow and verify its process is absent. Run with `AUTH_RESTART_PHASE=restore` next, retaining app data.

The seed phase creates its own disposable account through the native SDK and leaves it signed in temporarily. It emits a FOCUS_RESTART_PROBE record containing only the project, UID and fictional email. Save the run log privately, then use `node security/capture-restart-probe.cjs <seed-log> <preview-qa/expected.json>` from the repository root. The helper validates the dedicated project/test identity and refuses an output path outside ignored preview-qa. It never copies passwords or tokens.

Run restore with `--dart-define-from-file=preview-qa/expected.json` as well as the flags above. It checks the same native identity and Profile display, refreshes its token against Firebase and signs out. Afterward, set `$env:FOCUSNFLOW_PROBE_CLEANUP='yes'` and run `node security/cleanup-restart-probe.cjs preview-qa/expected.json` from the repository root using the already authorized Firebase CLI account. That helper verifies the exact UID/email pair in the dedicated project, deletes only that probe and confirms absence. Do not publish the expectations or logs. Finish both phases and cleanup promptly; investigate a failure rather than overwriting a probe or deleting unrelated users.

`flutter test` uninstalls integration-test APKs by default. Omitting `--no-uninstall` destroys local session data and invalidates this experiment. An initial temporary-file fixture also failed to survive the test lifecycle, so expected identity now travels in a private host record rather than app-cache storage. The restore build changes only test defines and retains application data; this tests restoration across process termination and APK replacement, not device reboot or app-data clearing. The seed uses the SDK directly, so this is not additional keyboard-entry evidence. SDK account deletion can require a fresh login after a long pause; owner-authorized targeted cleanup avoids storing a password merely to reauthenticate for cleanup.
