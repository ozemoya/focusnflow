# AI usage log

## November 30 2026 â€” Native process-restoration evidence

Codex assisted with issue 9: opted-in two-phase native tests and private expected-identity capture/targeted cleanup helpers. Accepted: storing only fictional UID/email expectations, retaining app data and verifying no process remained before restoration. Rejected: copying passwords/tokens, treating an automatically uninstalled APK as an ordinary restart, or broad account deletion. Referenced Firebase's official persistence guidance, the installed Flutter test runner and documented exact-account deletion API.

Failed-first evidence: default integration-test uninstall invalidated the first attempt; a retained-APK attempt still lost its temporary expectation file. Moved expectations to a private host record. Restoration/refresh then passed but client deletion required recent login after the debugging delay. Separated SDK sign-out from owner-authorized exact-probe cleanup instead of retaining a password to bypass that boundary.

Final fresh seed and restore runs each passed. The same native identity/Profile and live refresh survived process termination plus retained-data APK replacement; targeted cleanup confirmed absence for all three probes created by this run. Cleanup opt-in and private output-path guards were checked. Manual keyboard retry, Google flow, other project features and instructor approval remain unverified. No student learning, teammate work or metrics were fabricated.

## November 29 2026 â€” Native account integration evidence

Codex assisted with issue 8: an explicitly opted-in native integration test, dedicated emulator startup and targeted disposable-account cleanup. Accepted: asserting the project/existing-session boundary, using random in-memory fictional credentials and distinguishing installed SDK behavior from test-input behavior. Rejected: wiping emulator data, replacing an existing account, broad cleanup or counting a mock keyboard as manual OS-keyboard proof.

Actual results: cold boot resolved initial emulator ADB authorization after reconnect/server restart failed; a transient image lock was resolved only after task processes exited. The debug APK built/installed. Three native attempts exposed corrected-password input not sticking with the live IME; input-settlement changes and a speculative feedback-slot change did not solve it. The app change was reverted. With Flutter's test input channel, the installed form/native Firebase lifecycle test passed, including cleanup. All earlier attempts also ran targeted cleanup. The 36 unit/widget tests passed. Real keyboard retry, restart persistence, Google sign-in and reset delivery remain unverified; no student learning or teammate contribution is inferred.

## November 28 2026 â€” Registration flow

Codex assisted with issue 7: the registration contract/SDK method, new-account validation, confirmation/mode UI and ten unit/widget checks. Used the official Firebase Flutter password-authentication guide linked in docs/Increment_09_Status.md. Accepted: separating new-account policy from existing sign-in, preserving password content and relying on auth events for identity. Rejected: interpreting a returned form result as a verified session or treating local stubs as native/cloud signup proof.

Actual checks: the first full run exposed footer visibility and unsettled-scroll test failures; moved feedback above the form and corrected the helper waits. All 36 tests then passed and analysis was clean. Android inventory had no connected devices; no installed-device or student-learning result is claimed. No account records, provider or billing settings were changed by this increment.

The Android debug APK compiled successfully with the new registration flow; no installation was performed.

## November 27 2026 â€” Email provider and live cloud check

Codex assisted with issue 6: declaring/deploying email/password authentication and writing a separate guarded live REST smoke script. Reviewed the installed official Firebase CLI's auth provider deployment code and Firebase's official REST reference. Accepted: random disposable fictional accounts, in-memory credentials, explicit live-test opt-in and targeted cleanup. Rejected: claiming REST success proves native Flutter login/persistence, sending test reset emails or retaining credentials in logs.

Actual result: deployment succeeded; the final six-check live run passed and confirmed cleanup/deleted-account denial. The initial four-check run also cleaned up its disposable account. The opt-in refusal was verified. No student learning, Eziz contribution, device result, social login or paid-service authorization was invented.

## November 26 2026 â€” Startup and session state

Codex assisted with issue 5: Firebase startup/failure fallback, service injection, account-state stream mapping, Profile states and sign-out handling. Consulted official Firebase Flutter auth-state guidance, linked in docs/Increment_07_Status.md. Accepted: deriving identity from SDK events, clearing stale identity while a source changes/fails, and retaining signed-in state after a failed sign-out. Rejected: using the form route result as proof of a session or claiming stub restoration is native persistence evidence.

Actual checks: 26 Flutter tests passed; corrected three brace lints and final analysis was clean. The debug APK compiled. No installed-device login, native persistence, provider activation, learning outcome or teammate contribution was invented. The cloud-foundation work window is recorded as partial rather than completed.

## November 25 2026 â€” Dedicated Firebase project registration

Codex used the official authenticated Firebase and FlutterFire CLIs to create the dedicated FocusNFlow project and Android client configuration, based on the [official Flutter setup guide](https://firebase.google.com/docs/flutter/setup). Accepted: isolating the project from prior assignments and retaining demo-only rule tests. Rejected: treating registration as functional sign-in, enabling a paid plan or publishing server credentials.

The first FlutterFire lookup missed the newly created project; after a direct listing verified ACTIVE state, retrying succeeded. Configuration identity was cross-checked against the actual registered app. Runtime authentication remains unconnected; no student learning, peer verification or Eziz contribution is inferred from this setup.

Verification: seven Firestore emulator tests passed after the config merge, Flutter analysis found no issues, and the Android debug APK compiled with Google Services configuration. Compilation is not installation, sign-in or persistence proof.

## November 24 2026 â€” Firebase Auth adapter

Codex assisted with issue 3: official SDK dependencies, the email sign-in/reset adapter, safe error mapping, seven SDK-interface tests and the cloud-configuration handoff. Consulted the official Firebase Flutter Auth documentation linked in docs/Firebase_Auth_Setup.md. Accepted: explicit SDK injection and refusing missing identity. Rejected: silently switching the preview to an uninitialized Firebase singleton or treating SDK stubs as live authentication proof.

Actual checks: all 17 Flutter tests passed and the Android debug APK compiled. The first analyzer run found test brace lints and Firebase CLI Dart templates under node_modules; corrected the lints and scoped that external dependency tree out of Flutter analysis. No cloud configuration, paid service, live login, installed APK test, student contribution or learning claim was fabricated.

## November 23 2026 â€” Profile rules and emulator checks

Codex assisted with issue 2: the initial private-profile schema, deny-by-default Firestore rules and seven emulator tests. Consulted Firebase's official rules-unit-testing and field-access documentation, linked in security/README.md. Accepted: UID-based ownership, allowlisted fields, immutable creation time and server-generated timestamps. Rejected: trusting client roles/owner fields or treating emulator authentication contexts as live sign-in proof.

Actual result: `npm test` ran the local Firestore rules engine with a demo project and passed all seven checks. No cloud resources were provisioned, deployed or billed, and no UI changes were made. Eziz now has verified repository write access; no implementation, learning or review is attributed to him without his own evidence.

## November 22 2026 â€” Account form foundation

Codex assisted with issue 1: the account-service interface, supporting sign-in/reset form, local input validation, asynchronous request/error handling and eight account tests. Accepted: separating local form behavior from the eventual Firebase adapter, preserving passwords exactly, neutral reset wording and mounted checks. Rejected: pretending that a successful test double proves cloud authentication, or allowing the unconfigured app to create a fake session. The existing six-screen visual direction is preserved.

Actual checks: the first full suite found an existing lazy-list test failure; scrolling until the duration control is built fixed that test assumption. Final `flutter test` passed all 10 checks and `flutter analyze` found no issues. Firebase, installed-device authentication, Google sign-in and persisted sessions remain unverified. Neither student's learning nor Eziz's work is inferred from these automated checks.

## November 19 2026 â€” Codex

User direction: choose an approved Project 2 topic and start a new project, with Eziz Bagshiyev as teammate. Sources: official Project 2 overview, team instructions, presentation questions, and additional requirements.

Generated material: proposed FocusNFlow scope, six-screen preview, wireframe draft, proposal draft, architecture, test plan, and tentative ownership schedule. These are AI-assisted drafts for student review; they are not claimed as original unaided student work or as evidence of either member's completed implementation.

Accepted in this preparation: the approved topic and undergraduate scope. Changed from a generic study timer: added room freshness, membership enforcement, conflict handling, server-authoritative shared timing, required Firebase services, baseline evaluation, and individual evidence requirements. Rejected: treating a local countdown or static occupancy screen as proof of a synchronized cloud feature.

Verification: official requirement text was read live. Prototype navigation checks and static analysis are recorded in the preparation status. Firebase behavior and AI evaluation remain unverified. No student learning outcome, teammate contribution, peer test, metric, or signed statement has been invented.

Student follow-up: both members must review the plan, understand their assigned code, independently implement or materially verify owned tasks, and add what they accepted, changed, tested, and learned as development proceeds.

## November 20 2026 â€” Reference-driven UI increment

User supplied a three-screen illustrated reading-app reference and requested that FocusNFlow keep its study-organizer features while adopting that visual direction. Codex assisted with the six screen layouts, cream/forest/terracotta palette, native vector illustrations, navigation, and local-only preview controls. No illustration or screenshot is presented as a real campus occupancy report or a connected Firebase feature.

Changed after review: replaced the generic card list with distinct Today, Rooms, Groups, Plan, Focus, and Profile layouts; kept unavailable/unknown states explicit; captured actual Flutter-rendered screen images rather than fabricated app results. The SVG is now a visual overview containing the rendered screens, not a claim of fully editable Figma layers.

Verification: static analysis was clean before adding the updated tests; both widget checks passed after the restyle. They cover all six destinations, room filter state, duration selection without starting a shared session, and 320-pixel navigation at enlarged text. Each of the six rendered screens was visually inspected. No Android release-build, cloud, or AI-evaluation result is claimed by this UI increment.

## December 1–2, 2026 — Owner-only cloud profile

Codex assisted with the ProfileStore repository, supporting profile editor, injected Firestore service, nine additional validation/UI tests, a live JavaScript rules probe and these status updates. December 2 resumed the uncommitted December 1 slice, checked its saved evidence and reran Flutter tests/static analysis before publishing. This is AI-assisted implementation, not evidence of either student's independent understanding or Eziz's work.

Verified scope and limits are recorded in Increment_12_Status.md: deployed narrow rules, live disposable-record cleanup, 45 Flutter tests, seven local rules checks and debug compilation. The native editor itself has no installed end-to-end evidence. No peer feedback, approval, billing authorization, learning outcomes or evaluation metrics were invented.

## December 2 — Completing collaboration and helper flows

At the user's request, Codex implemented server-authorized membership/chat/session/timer commands, scoped rules, trigger inboxes, image access, a bounded scheduling helper, connected supporting screens and SDK service wiring. Initial checks passed seven service cases, eleven rule cases and nine complete local emulator integration checks. Subsequent availability-acceptance checks and native UI verification are recorded in the completion status. All tests use explicit synthetic data. Billing approval was requested before paid deployment. No Eziz contribution, peer test, real push delivery, approval or video is inferred from this implementation.

December 2 verification correction: an installed workspace test failed on the screenshot directory, then a test wait was incomplete. The corrected harness uses the application cache, bounded waits and retained test installation; its full local Android run passed. Review also found a workload-spread metric that omitted a zero-load day when an availability window crossed UTC midnight. The metric now includes all touched days, has a regression check, and the fixed evaluation/report were regenerated. Equal-deadline fragmentation is documented without claiming better completion. The report and 23-slide review deck were generated with Codex assistance; presenter reflections and peer feedback are left for actual participants.

December 2 paired native verification: all three explicit local timer phases passed across two AVDs, including 1.3 text scale on the second. Earlier engine-wrapper/cold-worker and cached-disabled-control failures were corrected before the passing run and are described in Paired_Timer_Verification.md. A timer-operation replay now returns a fresh clock sample without replaying the transition; its deterministic regression assertion passes. The two AVDs are not described as physical devices or production Firebase delivery.

December 2 expanded UI checks: the direct warm-brown Focus route and private course create/edit/delete now pass in the installed workspace run. A duplicate-key rendering regression was corrected with distinct picker/timer keys. Course rendering/subscription was made eager within a scroll view, keyboard focus is dismissed after save, and the harness waits for actual query/confirmed-control state. These were tested corrections rather than a fabricated uninterrupted pass.

December 3: Codex reconciled saved December 2 live Remote Config logs, guarded native integration test and two actual screenshots; documented both passing states, disposable-account cleanup, original-setting restoration and the initial test-APK downgrade issue. Updated cloud status to honor the user decision to keep billing disabled. No new student contribution, production service deployment or submission is claimed.

## December 3 continuation — implementation and verification

Codex preserved the initial OAuth/documentation working changes and confirmed the prepared patch was already present. Restored tooling access, rebuilt native Android, verified actual Google authentication with a fresh provider lookup and cold restart, and kept the real session for recording. Fixed messaging installation-ID opt-in and Admin SDK targeting, stable device IDs and duplicate deep-link handling. Added guarded development probes, repeatable isolated local-service startup, a connected free-service bridge, local Storage/device checks and the deployed room composite index/live query check. No billing was enabled.

Verification includes real direct/topic foreground FCM, a captured native development Crashlytics crash with readable console stack, and the connected native workflow's denied/granted notification permission, both trigger messages and background tap. A failed Remote Config run exposed emulator DNS; it was corrected before the passing connected run. Test error-hook restoration and stale release plugin registration were corrected in the harness/build workflow. Analytics activation and a saved funnel do not imply processed conversion counts. Review documents and recording checklist were reconciled with actual official requirements and the final destination. These are AI-assisted artifacts, not claims of student learning, Eziz's contribution, peer feedback, instructor approval, video or submission.

A later Analytics follow-up exposed overlapping notification-permission requests (automatic restoration versus explicit setup). The app now coalesces concurrent requests. The connected check includes an explicit diagnostics-retention flag solely to allow standard Analytics upload after its disposable accounts are removed; this flag is test-only, not the release default. A stale Android permission dialog after a failed test was dismissed before the rerun. No failed attempt is counted as a completed workflow.

December 3 peer feedback: the user supplied Uyiosa's actual review and confirmed project approval. Codex recorded the supplied wording without inventing a review date/device or Eziz contribution. Implemented clearer outdated-availability wording, a larger labeled timer and a high-contrast confirmed-finish panel with an honest unconfirmed-clock fallback. Dedicated widget/boundary and native one-minute checks were added for the feedback response. A developer retest is not represented as a second review by Uyiosa. Pure-local startup also explicitly disables native diagnostic collection left by an earlier connected build while preserving the stored consent preference.

Final package check: source checkpoint d4c8f79 was pushed and the December 3 prerelease published. Both exact tested APKs and the PowerPoint downloaded without credentials and matched local hashes. The normal live release preserved the real Google session through update/cold launch. Firebase CLI confirmed current Firestore rules already match production; a read-only Cloud Billing check returned billingEnabled=false. Analytics counts, personally attributable student ownership and the actual video remain open. Nothing was submitted to iCollege.

December 3 user clarification: Eziz helped develop the FocusNFlow concept. Recorded that specific user-confirmed contribution in README, Team_Contributions.md and the completion/recording records. This supersedes the earlier blanket unknown-contribution statement only for concept development. No implementation, testing, commits, detailed idea ownership or learning was inferred. A live funnel recheck still showed No data available; Realtime showed automatic events only, so a dedicated actual-action native check was started rather than inventing conversion counts.

Analytics follow-up: the live exploration still displayed No data available, while a dedicated actual-action native check confirmed the measurement service logged discover_groups, join_group and accept_session in order with local_demo attribution. Standard-mode upload was queued for approximately 8:50 PM Eastern; no numeric funnel counts or backend ingestion were invented. Eziz's user-confirmed concept contribution is credited separately from unverified technical ownership. No paid service or course submission was performed.

PowerPoint follow-up: updated slide 21 and speaker notes to credit Eziz for concept development, and slide 17 to distinguish logged device events from pending funnel counts. The 23-slide deck passed structural/layout/native-chart checks, rendered in PowerPoint, and the changed slides were visually inspected. Refreshed PPTX/PDF release downloads were checked against the exact local files. No app source or APK changed in this follow-up.

December 3 funnel repair: used official temporary Android Analytics diagnostic mode on emulator-5556 to resolve the queued upload; native measurement confirmed HTTP 204. Live Realtime then showed actual demo discovery/join/accept event counts 3/5/3. These were not described as user or conversion counts. Restored debug mode off, changed discovery to exact matching, and fixed the validation dates to December 2–3. Processed funnel results remain explicitly unverified. No data filter or billing change was made. Separately removed the user-specified recurring footer from all 23 PowerPoint slides, retaining slide numbers and the layout.

All three saved funnel steps were subsequently normalized to explicit Event name exactly-matches filters, preserving indirect ordering and the fixed validation dates. The actual saved report was checked again and still showed No data available; no processed funnel total was claimed. PowerPoint footer removal passed text checks over all 23 PDF pages and all-slide visual review.

December 5: Codex attempted a read-only processed Analytics funnel check in the chat browser. The saved property returned a missing-permissions dialog, so no funnel totals were inferred from another property. No account permissions or billing were changed.

## December 6 presentation cleanup

At the user's request, removed the recurring FOCUSNFLOW / time / presenter header from all 23 slides. Replaced slides 21–23's prompts with documented contributions, verified findings and actual package/submission details. Eziz receives concept-development credit; Myles's stated direction and no-billing requirement are distinguished from AI-assisted implementation/testing. No personal learning, Eziz code/test ownership or missing video URL was invented. The original native chart/workbook and layout were preserved after an import/export attempt omitted its workbook relationship. The corrected native package passed the presentation checks, rendered in PowerPoint, and the revised slides were visually inspected. No app, Firebase, billing or submission change was made.
