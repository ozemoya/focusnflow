# FocusNFlow

A campus study organizer built with Flutter and Firebase. Myles Miller (@ozemoya) and Eziz Bagshiyev (@ezizbagshiyev) are the undergraduate team. Implementation assistance and verification limits are recorded in [AI_Usage_Log.md](AI_Usage_Log.md); assigned roles are not claims of completed teammate work.

## Features

- Six illustrated destinations: Today, Rooms, Groups, Plan, Focus and Profile, using cream surfaces, forest-green controls and warm-brown timer panels.
- Email accounts and private profile/course preferences, with validation, request locking and session-aware state.
- Room search, capacity/amenity filters and explicit fresh, stale, unknown and offline occupancy. All current room records/reports are synthetic demonstration data, not campus sensor measurements.
- Capacity-protected circles, member-only chat, stable message retry IDs, deletion tombstones and owner removal.
- Private availability, session proposals/revisions, transactional acceptance conflicts across participants, and shared timers with server anchors, revisions and idempotent commands.
- A bounded local study helper compared with deadline-first on twelve fixed scenarios, with explicit uncovered work and measured limitations.
- Member-only image upload/download controls and prepared notification/configuration/diagnostic integrations.

## Readiness

The app code and local collaboration flow are implemented. This is a review build, not a claim that every required production service is verified. See [current completion matrix](docs/Completion_Status.md).

| Service | Actual evidence / remaining work |
| --- | --- |
| Authentication | Email lifecycle/restoration previously checked live and on Android. Google code exists; provider/OAuth setup and interactive verification remain open. |
| Firestore | Owner profile rules and production room/catalog rules deployed; profile live checks passed. Collaboration transactions and permissions pass local emulators. |
| Storage | Private image access, MIME and size checks pass the Storage emulator; production bucket remains unavailable with billing disabled by user choice. |
| Cloud Functions | Authenticated commands and two Firestore triggers pass emulators. Production deployment remains blocked with billing disabled by user choice. |
| FCM | Permission/token/open handling implemented, trigger inbox fallback verified locally; real device push delivery remains unverified. |
| Remote Config | Live native fetch and visible Plan labels passed with helper false and true; original setting restored. See [verification](docs/Remote_Config_Verification.md). |
| Analytics | Optional fixed feature events implemented; console events/funnel evidence remains open. |
| Crashlytics | Native plugin, optional error hooks and gated debug crash control implemented; real symbolicated crash/console evidence remains open. |

Billing was checked December 2 and is disabled. No paid plan or billing linkage was enabled. Production collaboration depends on the pending function deployment. The original proposal was submitted November 20; instructor approval has not been confirmed. The course domain currently fails DNS resolution, so presentation prompt paraphrases must be checked against the official page when available.

## Review downloads

- [Install-tested review APK](https://github.com/ozemoya/focusnflow/releases/download/review-2026-12-02/FocusNFlow_Review.apk)
- [PowerPoint with speaker notes](https://github.com/ozemoya/focusnflow/releases/download/review-2026-12-02/FocusNFlow_Presentation_Review.pptx)
- [All public review release assets](https://github.com/ozemoya/focusnflow/releases/tag/review-2026-12-02)

These are prerelease review files. Production collaboration setup and the real recording remain pending. APK hash/install scope: [Release_Verification.md](docs/Release_Verification.md).

## Review documents

- [23-slide presentation with speaker notes](docs/FocusNFlow_Presentation_Review.pptx) · [PDF preview](docs/FocusNFlow_Presentation_Review.pdf)
- [Questions-only Word review copy](docs/FocusNFlow_Questions_Only_Review.docx) · [PDF preview](docs/FocusNFlow_Questions_Only_Review.pdf)
- [Technical report](docs/FocusNFlow_Technical_Report_Review.docx) · [PDF preview](docs/FocusNFlow_Technical_Report_Review.pdf)
- [Proposal](docs/FocusNFlow_Proposal_Draft.docx), [requirements](docs/Requirements.md), [architecture](docs/Architecture.md), [plan](docs/Plan.md)
- [Backend checks](docs/Backend_Verification.md), [helper analysis](docs/Helper_Evaluation.md), [exact evaluation JSON](docs/Planner_Evaluation.json)

The deck targets a rehearsed 23-minute walkthrough; no recording or runtime is claimed. Both members must present their actual owned evidence. No peer feedback, teammate learning, signature, video link or final submission has been invented. The signed statement remains private and is not stored in this public repository.

## Run and verify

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
node_modules/.bin/firebase emulators:exec --config ../firebase.json --project demo-focusnflow --only auth,firestore,functions,storage "node workspace-smoke.mjs"
```

The smoke test uses only local Auth/Firestore/Functions/Storage emulators with fictional accounts. It refuses a non-demo project. It is separate from explicitly opted-in live checks. Native tests live in integration_test; workspace_device_test requires EMULATOR_WORKSPACE_TEST=true and local services reachable at 10.0.2.2. paired_timer_test runs seed on one emulator, pause on a second, then observe on the first using PAIRED_TIMER_PHASE. Never redirect these fixtures to production.

The normal Android app initializes the dedicated Firebase project. `--dart-define=USE_FIREBASE_EMULATORS=true` is only for a deliberately prepared local environment and is not the release default. Do not enable billing, deploy paid services or publish private records without authorization.

## Screens and evidence

![Current native six-screen overview](design/wireframes.png)

The overview is made from actual installed Android captures using fictional emulator data; it is not an editable Figma file. Supporting [shared timer capture](design/native-dec02/shared-timer.png) and [profile editor capture](design/native-dec02/profile-editor.png) show connected local SDK behavior. The static overview alone is not a cloud verification result.

Firebase application identifiers are public client configuration, not server credentials. Passwords, notification tokens, private keys, signed statements and student IDs must stay out of Git history. Release review builds use the existing local debug signing certificate for course installation; they are not Play Store releases. Final repository/video links, tested APK/deck access and each member's individual iCollege receipt still require verification before final delivery.
