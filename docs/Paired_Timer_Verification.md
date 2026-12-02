# Two-emulator native timer verification

December 2, 2026. integration_test/paired_timer_test.dart passed all three phases against local Firebase Auth/Firestore/Functions emulators in a single backend run:

| Phase | Native Android installation | Expected and observed |
| --- | --- | --- |
| seed | Pixel 7 Pro AVD / emulator-5554 | Two fictional accounts and an accepted session; running timer revision 1. |
| pause | AdaptiveFocus_Pixel4 AVD / emulator-5556 | Independent participant reads revision 1; its enabled Pause control commits paused revision 2. |
| observe | Pixel 7 Pro AVD / emulator-5554 | First participant reads the paused revision 2 from the server; Resume commits running revision 3. |

The second AVD used Android text scale 1.3 for the passing timer UI phase. These are two Android emulator installations, not two physical devices or a production deployment. Current model properties on both images report generic sdk_gphone16k_x86_64; AVD identities and display configurations distinguish the installations.

Failed-first evidence is retained privately: an initial wrapper invocation failed to resolve its engine revision; a later cold emulator worker failed to load; and an early Pause attempt read the unchanged running phase. The harness was changed to warm and verify the actual callable worker, wait for a server-confirmed enabled control rather than the first cached snapshot, and poll actual server state instead of assuming a fixed two-second delay. The final three phases passed with their expected revisions. A denial or unconfirmed action was never reported as success.

Separately, review found that replaying a committed timer operation returned the original clock sample. The backend now returns fresh serverNow for a replay while preserving the recorded revision/result, so an acknowledged retry cannot introduce an old time offset. The deterministic timer test verifies that correction. Operation receipts still prevent replaying the transition itself.

Private logs: preview-qa/completion-paired-emulators4.log and paired-seed/pause/observe.log. The test refuses to run without an explicit phase and is hardwired to the local demo project/10.0.2.2 services. No real account credentials or device tokens are published.
