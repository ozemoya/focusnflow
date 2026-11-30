# Increment 11 — Native process-restart persistence

November 30, 2026. Scope: [issue 9](https://github.com/ozemoya/focusnflow/issues/9).

Added an explicitly opted-in two-phase Android test. Seed creates a disposable fictional account through the real native Firebase SDK, confirms Profile identity and a forced live token refresh, and leaves that account signed in briefly. The final harness emits only project/UID/fictional email in a private host expectation record. No password or token is copied into that record, logs or repository. Restore checks the same identity/Profile and token refresh in a fresh application process, then signs out. A separate opted-in owner-authorized helper verifies/deletes only that exact probe and confirms absence.

## Failed-first setup evidence

The first seed passed, but restore failed because the fixture was missing. Inspection of Flutter's installed integration-test runner and `flutter test --help -v` established that integration APKs are uninstalled by default. Android also reported the package absent. This invalidated the experiment; it was not evidence that a normal app restart loses Firebase authentication.

The disposable account from that invalid setup was removed using the existing authenticated Firebase CLI client and the documented project account-deletion endpoint. Before deletion, an exact fictional email from this run's SDK log and its SDK UID were matched against a targeted account lookup. A subsequent targeted lookup confirmed absence. No broad account export/deletion or credential printing occurred. The temporary cleanup helper and run logs remain private under ignored tools/preview-qa.

Repeated seed with `--no-uninstall`: passed, but the temporary-file expectation fixture was again absent during restore even though the package remained installed. This was another harness-fixture failure; no authentication-loss conclusion was drawn. Recovered the expected UID/email from that seed's own SDK log into an ignored private host record, then removed the cache-fixture dependency from the final harness.

With host expectations, restored identity/Profile and forced token refresh succeeded, but the first run failed during client-side account deletion with requires-recent-login after the debugging delay. That is a sensitive-operation reauthentication boundary, not proof that restoration failed. Changed restore cleanup to SDK sign-out plus separate owner-authorized targeted deletion; the recovered probe's final restore run passed and its absence was confirmed through the cleanup helper. No password was retained simply to bypass recent-login checks.

Started a fresh seed with the final emitted-record harness and `--no-uninstall`: passed. Captured its private expectations with the checked-in helper, force-stopped only com.example.focusnflow and verified no app process remained before the final restore. Final restore passed: the same SDK UID/email and Profile were restored, a forced live token refresh succeeded and SDK sign-out completed. The separate targeted cleanup helper then confirmed that the disposable account was absent. Both final seed and restore each passed their one native test. The test uses a second retained-data APK build with changed test defines; it must not be described as a reboot or data-clearing test.

All three probes created during this run were cleaned up with exact-identity checks and confirmed absence. Verified that cleanup refuses without explicit opt-in and that the capture helper refuses to write expectations outside ignored preview-qa. These are resource/privacy guards, not simulated cloud outcomes.

Static analysis reported no issues. No application UI/source, provider configuration, paid plan or six-screen design changed. Existing unit/widget checks were not repeated because only a separate integration-test file and documentation changed; their last result is 36 passing checks from increment 10.

Manual keyboard/autofill retry, Google sign-in, reset delivery, Firestore/profile integration, rooms/groups and the remaining project requirements are still open. Eziz's repository write permission was verified again; his own implementation or independent verification evidence remains needed. Instructor approval is unconfirmed.

Verified the emulator reports Android 17/API 37. After cloud cleanup, removed only the task's integration-test APK and shut down the headless emulator. No other app or device was cleared. Final Dart analysis was clean; the helper scripts passed syntax/execution checks including the privacy/opt-in guards.

References: [Firebase Flutter auth-state/persistence guidance](https://firebase.google.com/docs/auth/flutter/start), the installed Flutter integration-test runner and [targeted account deletion API](https://cloud.google.com/identity-platform/docs/reference/rest/v1/projects.accounts/delete).
