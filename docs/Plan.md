# Incremental development plan

Board columns: Backlog -> Ready -> In progress -> Review -> Verified -> Done. A feature moves to Done only after its owner links implementation, review and reproducible evidence. Proposed responsibility is not a contribution claim. Each member commits only their own work; no rewritten or invented history.

| Dates in 2026 | Increment | Planned result |
| --- | --- | --- |
| Nov 19â€“22 | Proposal and setup | Six layouts, scope, acceptance matrix, repository, team review, individual statements and proposal by 11:59 PM Nov 22. |
| Nov 23â€“26 | Cloud foundation | Auth including social/reset; schema, rules and initial service plumbing, each separately verified. |
| Nov 27â€“30 | Rooms and groups | Fresh/stale/unknown occupancy, membership capacity, private ordered chat and image handling. |
| Dec 1â€“4 | Sessions and timer | Conflict-safe acceptance; two-device timer start/pause/resume and reconnect. |
| Dec 5â€“7 | Helper evaluation | Fixed scenarios, deadline-first baseline, measured metrics and fallback. |
| Dec 8â€“10 | Reliability and revision | Required Firebase console evidence, failure tests, genuine peer feedback and tested revision. |
| Dec 11â€“12 | Packaging and rehearsal | Install-tested release, deck, both presenters, 23-minute target recording and accessible hosting. |
| Dec 13 | Submission | Verify all four artifact links; submit GitHub and video URLs before 11:59 PM. |

These are work windows, not a scheduled automation or completed milestones. Keep increments small enough to review and demonstrate. Record actual progress, failures and scope changes when they happen.

November 26 checkpoint: cloud foundation is partial. Project/Android registration, local rules, SDK adapter and startup/session UI are implemented; real provider activation, registration/social flow, installed-device persistence and Firestore integration remain open. Finish account verification before authenticated rooms/groups. Carry this work into the next increment rather than claiming the Nov 23â€“26 phase complete.

November 27 checkpoint: email/password is now enabled and a disposable live REST lifecycle check passed with cleanup. Native account registration/login/persistence, Google flow and Firestore integration remain open; REST evidence does not complete the device/account phase.

November 29 checkpoint: native email form/SDK lifecycle passed on one installed emulator using test-channel input. Manual keyboard retry failed to retain replacement text in earlier attempts and remains an open verification item. Restart persistence, Google flow and Firestore integration are still open; the account phase remains partial.

November 30 checkpoint: same-account restoration now passes across app-process termination and a retained-data integration APK update on one emulator. Manual keyboard retry, Google flow and Firestore/profile integration remain open. Rooms/groups have not reached their planned Nov 27â€“30 result; the December 13 delivery remains at risk at the current pace. Eziz should independently own a concrete feature or device-verification task and commit his actual work; proposed ownership is not evidence that it happened.

December 2 checkpoint: completed verification/documentation of the December 1 owner-only cloud profile slice (increment 12). Forty-five Flutter tests, static analysis, debug compilation, seven local rules checks and seven live JavaScript backend checks have passed; native editor end-to-end behavior is still unverified. Rooms/groups and the scheduled timer phase remain behind plan. Next coherent increment is the authenticated room catalog with explicit unknown/stale occupancy; Google sign-in and manual keyboard verification can proceed independently. Eziz has write access, verified December 2. Proposed independent work for Eziz: implement and verify Google sign-in or record genuine manual-device account tests and commit his own changes; no contribution is claimed until it exists.

December 2 accelerated completion request: core collaboration commands, room discovery, private course/preferences, published availability, session conflicts, shared timers, image controls and the bounded helper are now implemented. Installed workspace verification passed against local emulators; production Functions/Storage still need approved billing and deployment. Required service console evidence, real peer review, instructor status, each presenter’s genuine owned evidence, recording and final submission remain dependencies rather than completed claims. The earlier dated windows remain historical planning; current completion state is in Completion_Status.md.

December 3 checkpoint: published the guarded live Remote Config test and both native screenshots after checking saved passing logs and cleanup. Billing is explicitly kept disabled by user choice. Next increment: reconcile review deck/report with this evidence; Google provider/console verification requires restored browser access. Production Functions/Storage need an instructor-approved alternative while billing remains disabled.
