# Recording readiness checklist

Use this alongside Official_Requirements_Check.md and Completion_Status.md. This is a demonstration outline, not a fabricated first-person explanation or contribution statement.

## Before recording

- Keep billing disabled. Start the local services using No_Billing_Demo.md; the computer must stay running during the demo.
- Preserve the real Google-signed-in app on emulator-5554. Use emulator-5556 for fictional local collaboration. Explain the separation: real social Auth/free telemetry, local Functions/Storage, synthetic accounts and room data.
- Show an actual clean build, versions and current tests. Use the current install-tested APK, not a stale release download.
- Open the actual FCM, Remote Config, Analytics and Crashlytics evidence. A configured service or empty funnel does not count as a successful feature demonstration.
- Credit Eziz's user-confirmed help developing the concept. Confirm both members' personally understood code and one lifecycle question each; concept participation alone does not identify implementation/testing ownership. Use Uyiosa's supplied feedback and the documented actual retest in Peer_Feedback_Response.md. Do not read invented learning or teammate claims.

## Suggested 23-minute run

| Minutes | Show | Requirement |
| --- | --- | --- |
| 0–2 | Team, problem, scope and architecture; disclose local/free-service boundaries | Setup and honest evidence |
| 2–5 | Email account, real Google session/restoration, profile and private courses | Authentication and ownership |
| 5–9 | Rooms capacity/amenity/freshness, group join/capacity/removal, ordered member chat and failure recovery | FOC-U1; Firestore/rules/index |
| 9–13 | Propose/accept conflict, revise, notify, timer start/pause/reconnect across two emulators | FOC-U1; Functions/FCM |
| 13–16 | Member image upload/progress/retrieval, permission denial/inbox fallback, notification tap | Storage and notifications |
| 16–19 | Suggested helper vs deadline-first, measured conflicts/balance/uncovered work and infeasible fallback; live toggle | FOC-U2 and Remote Config |
| 19–21 | Actual Analytics events/funnel and captured readable development crash | Diagnostics |
| 21–23 | Each member's owned lifecycle question, tests, actual feedback/retest, limits and four artifact links | Individual explanation and final package |

Adjust speaking time so both members materially explain their own work. Visible IDs must include FOC-U1, FOC-U2 and each presenter's chosen lifecycle ID. Do not claim a production Functions/Storage deployment.

## Before submission

Repository, direct video URL, PowerPoint and tested APK must all open signed out or with the grader's approved access. README must link the deck and APK. Each student submits their repository and video entries to **Project 02 - Final #2**, Dropbox **4905468**, due **December 13, 2026, 11:59 PM**. Recheck the form immediately beforehand and verify each student's receipt afterward. Nothing has been submitted by this work.
