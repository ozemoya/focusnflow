# Live Firebase service evidence — December 3, 2026

Billing remains disabled on Spark. These checks do not claim deployed production Functions or Storage.

| Requirement | Observed result | Reproduction / evidence |
| --- | --- | --- |
| Social Auth | Actual Google chooser selection reached authenticated workspace. Firebase Auth independently reported `google.com` and a recent login. Cold restart retained session. | Google_SignIn_Verification.md; design/google-signin/signed-in-restart.png; scripts/verify-google-session.cjs |
| Composite index | Deployed room capacity/name index; authenticated capacity-filtered, name-ordered live query and empty-result boundary passed. Probe account removed. | firestore.indexes.json; security/room-index-live.mjs; private preview-qa/room-index-live-ready2.log |
| FCM transport | Actual Android foreground receipt of direct and unique-topic messages passed. Temporary topic was unsubscribed and private target file removed from device. | lib/development/service_probe.dart; scripts/send-fcm-probe.cjs; private preview-qa/live-services-device-current.log |
| Remote Config | Actual helper false and true Plan behavior passed; original value restored. | Remote_Config_Verification.md; design/remote-config/ |
| Crashlytics | Actual native fatal development test crash captured. Issue console shows version 1.0.1 (4), Android 17, event Dec 3 at 7:34:44 PM and readable Kotlin/Java stack. Restart reported previous native crash and requested pending upload. | Console issue below; gated development probe; private preview-qa/live-services-device-current.log |
| Analytics | User-authorized no-cost activation completed with optional sharing off. Property 567185477 dashboard shows one recent active test device. Live Realtime custom events verified after accepted upload; processed funnel totals remain unverified. | Funnel below; installed actual-action check passed; processed counts unverified |

Crash issue: https://console.firebase.google.com/u/2/project/focusnflow-myles-eziz/crashlytics/app/android:com.example.focusnflow/issues/ece9690113b884780b157ecd849ebd37?time=7d&types=crash

The displayed stack identifies `FlutterFirebaseCrashlyticsPlugin.crash$lambda$0` at `FlutterFirebaseCrashlyticsPlugin.kt:82`, followed by readable Android Handler and Zygote frames. This is native debug crash evidence. It does not establish release Dart obfuscation mapping or a physical-device test. Two console crash events do not imply two real human users.

Saved funnel: https://analytics.google.com/analytics/web/?authuser=2&hl=en#/analysis/a418437394p567185477/edit/EwcYRA8vTeKNHGxpe_kp9A

Closed funnel steps: event name exactly matches `discover_groups`, followed indirectly by `join_group`, followed indirectly by `accept_session`. Counts must come from actual successful commands and navigation; no values are fabricated. Connected demo events carry `data_source=local_demo`. Synthetic accounts and rooms are disclosed.

The SDK now uses installation-ID registration, requiring the explicit Android messaging opt-in and Admin SDK 14.5.1 `fid` targeting. Updating that mismatch fixed actual transport. FIDs and OAuth credentials stay in ignored/private files and are excluded from public evidence. Development crash/probe entrypoints are opt-in and are not invoked by the normal app.

## Connected workflow verification

The complete native connected workflow passed on December 3 (94 seconds): Remote Config fetch, notification denial and later grant, installation-ID registration, real FCM receipt from both emulated Firestore triggers, background notification tap and a single correct group route. The safe screenshot is `design/notifications/background-tap.png`. Actual successful local-data actions requested Analytics events. This closes the tested Android permission/foreground/background delivery/deep-link paths; it does not claim cloud Function deployment, physical devices or exactly-once push. Private run log: `preview-qa/connected-native-network-fixed.log`.

Google documents that standard reports/Explorations can take 24–48 hours to process data: [confirm data collection](https://support.google.com/analytics/answer/9333790?hl=en). This is a possible processing limit, not proof that the missing custom-action counts have been received; keep that check open until actually visible.

## Follow-up funnel check — December 3, 2026

Reopened the saved **Today / December 3** exploration in the live Analytics console. It still showed **No data available**, so no numeric step counts or conversion rates are verified. This is not evidence that the counts equal zero. Realtime at this check showed only automatic `session_start` and `user_engagement` events.

A dedicated installed check then performed actual group discovery, successful group creation/join and successful session acceptance against the isolated local backend. Android's Analytics measurement service independently logged `discover_groups`, `join_group` and `accept_session` in that order at approximately 8:15 PM Eastern, with `data_source=local_demo`. Debug Analytics mode was disabled. The native service scheduled the standard batch upload for approximately **8:50 PM Eastern** (its logged delay was about 2,094 seconds at 8:15:50 PM). This is a scheduled upload, not proof of upload, backend ingestion or processed funnel counts. Device timezone was confirmed as America/New_York.

Reproduction: `integration_test/analytics_actions_device_test.dart` with `USE_FIREBASE_EMULATORS=true`, `CONNECT_FREE_FIREBASE_SERVICES=true`, and optional `KEEP_DEMO_DIAGNOSTICS_ENABLED=true` so pending standard events can upload. It refuses an existing local session and deletes only its own fictional accounts. The host backgrounds the app after its upload marker, then returns it to the foreground before teardown. Private logs: `preview-qa/analytics-actions-native.log` and `preview-qa/analytics-queue-evidence-private.log`. Do not publish raw measurement identifiers.

Recheck the saved funnel after the actual upload and processing. A diagram, SDK log or scheduled batch does not substitute for the live numeric result. Billing was not changed.


## Upload blockage resolved and funnel corrected

At approximately 8:25 PM Eastern on December 3, temporarily enabled the documented Android Analytics development diagnostic mode on emulator-5556 and cold-launched the existing connected release. This caused its queued batches to upload; native measurement service confirmed HTTP 204 success. No feature events or conversion values were fabricated. Debug mode was restored to off and the normal app restarted afterward.

The actual Realtime console subsequently displayed `discover_groups=3`, `join_group=5`, `accept_session=3` in its current 30-minute window. These are event counts from disclosed synthetic local workflows on a test installation, not three/five people or verified funnel conversions. Realtime counts change as the window advances. This supersedes the earlier automatic-events-only observation and scheduled-upload uncertainty.

Changed discovery from a substring condition to an exact event-name match and fixed the validation date range to Custom / December 2–3, 2026 so the recorded run does not disappear when the relative Today window moves. Join and accept remain exact event conditions in indirect sequence. The saved exploration still required processed results at the latest check; do not infer funnel-user counts from independent event totals. Details: Analytics_Funnel_Verification.md.
