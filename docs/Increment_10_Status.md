# Increment 10 — Native Android account verification

November 29, 2026. Scope: [issue 8](https://github.com/ozemoya/focusnflow/issues/8).

Added an explicitly opted-in integration test using the actual Flutter account form and native Firebase SDK against the dedicated project. It refuses to replace an existing account session and generates a random fictional @example.invalid account/password in memory. It checks registration, sign-out, wrong-password denial, valid login to the same UID, forced ID-token refresh and targeted account deletion/sign-out. No email is sent; credentials are not printed or stored. A failed/missing creation response can still require manual cleanup investigation, as documented in integration_test/README.md.

Environment: existing Pixel_7_Pro AVD, Android 17 / API 37, sdk_gphone16k_x86_64. Launched headlessly without wiping user data or saving a snapshot. The initial restored emulator was unauthorized over ADB. Reconnecting/restarting ADB did not resolve it. A cold boot resolved authorization; one cold-start attempt first hit a temporary image lock while the previous task process was exiting. Retried only after verifying all task emulator processes had exited. No device data or keys were deleted.

The integration-test debug APK built and installed successfully. `flutter test` passed all 36 existing unit/widget checks after adding the SDK integration-test dependency. The final native integration run passed its one account-lifecycle test, including live registration, SDK sign-out, wrong-password denial, correct login to the same UID, forced token refresh, targeted deletion and signed-out Profile confirmation. These are real native Firebase/network results with the actual Flutter form and button handlers.

The first three native attempts failed during password correction after the intentional bad-login case. An added boolean-only check confirmed the controller did not retain the replacement text when the real IME was involved. Waiting for input settlement did not resolve it. A speculative stable-feedback-slot app change also did not resolve it and was reverted. The final test registers Flutter's test text-input channel instead; this isolates the form/SDK integration from keyboard behavior. It does not prove the real keyboard/autofill retry works. Each earlier run executed targeted cleanup successfully through its finally block; no test account was intentionally retained. Passwords and tokens were not printed. Private failed-first/final logs are retained under ignored preview-qa.

This test does not cover manual OS-keyboard input, app-process restart, reboot, data clearing, reset delivery or Google sign-in. Those remain separate evidence requirements. The six primary layouts and reference design are unchanged; no application feature or cloud provider/billing setting changed. The new test used only its own temporary fictional accounts.

Eziz's repository write permission was reconfirmed. Access does not establish a contribution; his own implementation or independent verification and attributable commit are still needed. Instructor approval remains unconfirmed.

Final static analysis found no issues. The task's headless emulator was shut down after account cleanup and test completion; no other device was stopped.
