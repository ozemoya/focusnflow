# Increment 12 — Owner-only saved study profile

Implementation and cloud checks December 1; verification/documentation completed December 2, 2026. Scope: [issue 10](https://github.com/ozemoya/focusnflow/issues/10).

## Behavior

Signed-in Profile opens a supporting editor for display name and a saved reminder preference. Existing cream/forest styling and six primary screen roles remain. The preference explicitly does not send notifications. Server reads expose a retry on failure. Saves validate a trimmed 1–80-character name, lock duplicate requests and acknowledge success only after the transaction succeeds. Creation time is preserved; update time comes from the server. Session loss hides and clears private fields. Controllers and subscriptions are disposed.

The repository rejects a mismatched UID before accessing Firestore. Deployed rules independently restrict each owner to their own direct get/create/update and exactly four fields. Listing, deletion, role injection, other-account access and all other collections remain denied.

## Cloud setup and failed-first evidence

The first database creation failed because the Firestore API was disabled. Enabled that API and created the default Standard database in us-east1 in the existing dedicated focusnflow-myles-eziz project, then compiled/deployed firestore.rules. No billing account linkage or paid-plan change was requested or performed. FlutterFire configuration still targets the existing Android registration.

The first live profile owner write was denied. The probe was changed to initialize Auth and verify a fresh token's project/UID before initializing Firestore; the next run passed. Rules propagation could also have contributed, so initialization order is not claimed as a proven root cause. Cleanup ran for generated probes; no intentional test records remain from the successful run.

## Verified results

- Flutter tests: 45 passed, including nine profile cases covering absent-profile creation, trimmed save, boundaries, unauthorized repository entry, pending save/sign-out, load retry, write failure and narrow-screen enlarged text. Rerun December 2 also passed.
- Flutter static analysis: clean. Debug Android APK compiled December 1 after the production UI changes.
- Local Firestore rules suite: seven checks passed and emulator shut down.
- Live JavaScript SDK: seven checks passed against deployed rules: owner create/read, owner update preserving creation time, 80/81 boundary, role injection denied, enumeration denied, other-account read/write denied and anonymous read denied. Expected permission-denied logs are denial evidence, not unexpected failures.
- Successful live run removed its two generated Auth accounts and verified the exact generated profile paths absent. This does not mean two existing profile documents were deleted.
- Explicit opt-in guard refused the live test without its environment flag.

Reproduce local checks with flutter test, flutter analyze and npm test in security. The optional live script and its cleanup boundary are described in security/README.md. Detailed run logs remain private under ignored preview-qa; credentials and probe identities are not published.

## Limits and next work

Widget tests use fakes. The live JavaScript check does not exercise the Dart repository on Android. No installed native profile-edit/relaunch, device reboot, realtime listener or notification behavior is claimed. Courses, availability, Google sign-in, rooms/groups, scheduling, shared timer, helper evaluation and remaining Firebase services are incomplete. The illustrated overview still depicts an unconfigured preview, not the authenticated editor.

The schedule is behind the rooms/groups milestone. Next increment should deliver the authenticated room catalog with honest occupancy freshness, while Eziz independently owns and documents real work. His repository write access was verified December 2; no teammate contribution is inferred from access. Instructor approval remains unconfirmed. A fresh official course-page read failed this run; no changed requirement was inferred from that failure.
