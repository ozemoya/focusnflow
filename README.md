# FocusNFlow

A campus study organizer built with Flutter and Firebase. Myles Miller (@ozemoya) and Eziz Bagshiyev (@ezizbagshiyev) are the undergraduate team. Implementation assistance and verification limits are recorded in [AI_Usage_Log.md](AI_Usage_Log.md); assigned roles are not claims of completed teammate work. The user confirmed that Eziz helped develop the project concept; this credits concept development only. See [contributions](docs/Team_Contributions.md).

## Features

- Six illustrated destinations: Today, Rooms, Groups, Plan, Focus and Profile, using cream surfaces, forest-green controls and warm-brown timer panels.
- Email accounts and private profile/course preferences, with validation, request locking and session-aware state.
- Room search, capacity/amenity filters and explicit fresh, stale, unknown and offline occupancy. All current room records/reports are synthetic demonstration data, not campus sensor measurements.
- Capacity-protected circles, member-only chat, stable message retry IDs, deletion tombstones and owner removal.
- Private availability, session proposals/revisions, transactional acceptance conflicts across participants, and shared timers with server anchors, revisions and idempotent commands.
- A bounded local study helper compared with deadline-first on twelve fixed scenarios, with explicit uncovered work and measured limitations.
- Member-only image upload/download controls and prepared notification/configuration/diagnostic integrations.

## Readiness

The no-billing collaboration and connected notification workflows pass on Android. Google authentication, Remote Config and a readable native crash report are verified. Analytics funnel counts and individual ownership evidence remain open. The [completion matrix](docs/Completion_Status.md) records the peer feedback retest and the December 9 submission status.

| Service | Actual evidence / remaining work |
| --- | --- |
| Authentication | Email lifecycle checked. Actual Google sign-in, authenticated Firebase `google.com` provider lookup and signed-in cold restart passed on this OMEN December 3. See [verification](docs/Google_SignIn_Verification.md). |
| Firestore | Production owner/profile and room rules deployed. Capacity/name composite index deployed and authenticated live query passed; disposable probe account removed. Collaboration commands and rules checked locally. |
| Storage | Private image access, MIME and size checks pass the Storage emulator; production bucket remains unavailable with billing disabled by user choice. |
| Cloud Functions | Authenticated commands and two Firestore triggers pass emulators. Production deployment remains blocked with billing disabled by user choice. |
| FCM | Real native foreground direct and topic messages received on Android. Both local trigger messages, denied/granted permission and background tap to the correct group passed in the connected variant. |
| Remote Config | Live native fetch and visible Plan labels passed with helper false and true; original setting restored. See [verification](docs/Remote_Config_Verification.md). |
| Analytics | Actual discovery, join and acceptance events now received in the live Realtime console after the queued upload was resolved. Exact-step funnel and fixed validation dates configured; processed funnel totals remain pending. |
| Crashlytics | Actual gated native development crash captured; console shows readable Kotlin/Java stack for version 1.0.1 (4). Release Dart obfuscation symbols are not claimed. |

Billing was checked again December 3 and remains disabled on Spark. No paid plan or billing linkage was enabled. Production collaboration depends on the pending function deployment. The original proposal was submitted November 20; the user confirmed project approval on December 3 (original instructor message not inspected). The official assignment was reread in the user's Chrome on December 3; see [requirements and final destination](docs/Official_Requirements_Check.md).

## Review downloads

- [Presentation video — 23:11](https://drive.google.com/file/d/19kVc_Mc39N_4uShH_9ZI56CuxtPywohb/view?usp=sharing) — supplied December 9, 2026; signed-out playback and displayed duration checked. The entire recording has not been independently audited.
- [Install-tested review APK](https://github.com/ozemoya/focusnflow/releases/download/review-2026-12-03/FocusNFlow_Connected_Demo.apk)
- [Live review APK for actual Google sign-in](https://github.com/ozemoya/focusnflow/releases/download/review-2026-12-03/FocusNFlow_Live_Review.apk) — production Functions/Storage remain unavailable.
- [PowerPoint with speaker notes](https://github.com/ozemoya/focusnflow/releases/download/review-2026-12-03/FocusNFlow_Presentation_Review.pptx)
- [All public review release assets](https://github.com/ozemoya/focusnflow/releases/tag/review-2026-12-03)

These are prerelease review files. The connected APK requires local services on the computer. Use [setup](docs/No_Billing_Demo.md) and the [recording checklist](docs/Recording_Readiness.md). The recording is now linked above; remaining feature and individual-evidence limits are documented in the completion matrix. APK hash/install scope: [Release_Verification.md](docs/Release_Verification.md).

## Review documents

- [22-slide presentation with speaker notes](docs/FocusNFlow_Presentation_Review.pptx) · [PDF preview](docs/FocusNFlow_Presentation_Review.pdf)
- [Questions-only Word review copy](docs/FocusNFlow_Questions_Only_Review.docx) · [PDF preview](docs/FocusNFlow_Questions_Only_Review.pdf)
- [Technical report](docs/FocusNFlow_Technical_Report_Review.docx) · [PDF preview](docs/FocusNFlow_Technical_Report_Review.pdf)
- [Proposal](docs/FocusNFlow_Proposal_Draft.docx), [requirements](docs/Requirements.md), [architecture](docs/Architecture.md), [plan](docs/Plan.md)
- [Backend checks](docs/Backend_Verification.md), [helper analysis](docs/Helper_Evaluation.md), [exact evaluation JSON](docs/Planner_Evaluation.json)

The supplied recording displays a 23:11 runtime. Playback access and duration are verified; full coverage, both members' individual explanations and remaining feature evidence are not inferred from the runtime. No teammate learning, signature or submission receipt is invented. The signed statement remains private and is not stored in this public repository.

## Run and verify

### Run without billing

Follow the [local demo guide](docs/No_Billing_Demo.md) for the emulator-backed setup. Start the backend from the repository root and keep that terminal open.

```sh
node scripts/local-demo.cjs start
```

Open a second terminal at the repository root to verify the backend, build the app, and list connected Android emulators.

```sh
node scripts/local-demo.cjs verify
node scripts/local-demo.cjs build
adb devices
```

Run `node scripts/local-demo.cjs install emulator-5554`, replacing `emulator-5554` with the ID of your Android emulator. Create fictional email accounts inside the app.

The demo uses the separate `demo-focusnflow` project and hides Google login and cloud telemetry controls. It requires this computer's local backend; it is not a standalone Internet service. Google remains in the live build because the official assignment requires one social provider. Local Functions/Storage checks do not establish FCM delivery or Analytics/Crashlytics console results.

### Other checks

Use the pinned versions in pubspec.lock and the npm lockfiles. Flutter/Dart and Android setup are required; the functions deployment runtime is Node 22 (local emulator verification used host Node 24).

```text
flutter pub get
flutter analyze
flutter test
npm ci --prefix functions
npm test --prefix functions
cd security
npm ci
npm test
npm run test:smoke
```

The npm checks start their own emulators on the same ports as the local demo. Stop the demo before running them. If you already have the demo running, use `node scripts/local-demo.cjs verify` from the repository root to run the workspace smoke test against that instance. The smoke test uses fictional accounts and only accepts the `demo-focusnflow` project.

Native tests live in `integration_test`. The workspace device test requires `EMULATOR_WORKSPACE_TEST=true` and local services reachable at `10.0.2.2`. The paired timer test uses `PAIRED_TIMER_PHASE` to seed on one emulator, pause on a second, and observe on the first. Never redirect these fixtures to production.

The normal Android app initializes the dedicated Firebase project. `--dart-define=USE_FIREBASE_EMULATORS=true` is only for a deliberately prepared local environment and is not the release default. Do not enable billing, deploy paid services or publish private records without authorization.

## Screens and evidence

![Current native six-screen overview](design/wireframes.png)

The overview is made from actual installed Android captures using fictional emulator data; it is not an editable Figma file. Supporting [shared timer capture](design/native-dec02/shared-timer.png) and [profile editor capture](design/native-dec02/profile-editor.png) show connected local SDK behavior. The static overview alone is not a cloud verification result.

Firebase application identifiers are public client configuration, not server credentials. Passwords, notification tokens, private keys, signed statements and student IDs must stay out of Git history. Release review builds use the existing local debug signing certificate for course installation; they are not Play Store releases. See the [December 9 verification update](docs/Completion_Status.md#december-9-recording-and-submission-update) for artifact access and individual submission status.
