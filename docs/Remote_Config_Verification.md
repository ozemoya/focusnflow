# Live Remote Config verification

Executed December 2, 2026; evidence reconciled December 3.

The guarded `integration_test/remote_config_device_test.dart` ran on the Pixel 4 Android AVD against the actual `focusnflow-myles-eziz` project, with emulator mode false. Each run required no existing signed-in user and created only its own disposable fictional Auth account.

| Published helper value | Successful live fetch | Visible Plan action | Result |
| --- | --- | --- | --- |
| false | yes | Build deadline-first plan | passed |
| true | yes | Compare study plans | passed |

Actual native captures: [disabled](../design/remote-config/helper-false.png) and [enabled](../design/remote-config/helper-true.png).

Both logs recorded `REMOTE_CONFIG_PROBE_ACCOUNT_REMOVED` and `All tests passed!`. The publishing harness restored the original helper parameter in its finally block using the latest template and ETag, preserving unrelated settings. Private raw logs remain in ignored `preview-qa/remote-config-*.log`.

The first install encountered a version-code downgrade from the release APK to the debug integration APK on the dedicated test AVD. The runner replaced that test installation before the passing run. This does not demonstrate upgrade persistence or two-device collaboration.

The test is skipped unless `LIVE_REMOTE_CONFIG_DEVICE=true`; `EXPECTED_HELPER` selects the asserted state. Do not run it against an existing real signed-in session. No production app source changed, so the previously reviewed release APK was not rebuilt. This verifies Remote Config only, not Google sign-in, Analytics, Crashlytics, push delivery, Functions deployment or Storage availability.
