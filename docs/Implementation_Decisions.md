# Implementation decisions and actual schema

December 2, 2026. These decisions explain the implemented undergraduate scope; the submitted proposal remains a historical plan, not proof of instructor approval.

| Challenge | Compared approaches | Current choice and trade-off |
| --- | --- | --- |
| Occupancy | Static available label vs timestamped snapshots | Firestore snapshots plus a 15-second age reevaluation. Missing, future, >5-minute and cached reports never confirm availability. Current records are synthetic. |
| Membership | Per-member documents vs a bounded member array | Server transactions on a group array capped at 20 members simplify atomic capacity and rule checks. This is deliberately a small-group model. An authenticated catalog exposes counts/course labels without private member IDs. |
| Scheduling | Client overlap check vs shared backend calendars | Acceptance reads private free-time windows and participant calendar documents before writing all reservations. Shared documents serialize competing overlaps; adjacent intervals are permitted. Organizer/group-owner confirmation is the current policy; per-invitee consent is a future improvement. |
| Timer | Independent countdowns vs server anchor/revision | Server phase, remaining duration, anchor and operation receipts are authoritative. Clients sample clock offset and interpolate display; unconfirmed state is labeled and cached controls wait for the server. Replays return a fresh clock sample without repeating the operation. |
| Helper | Deadline-first vs bounded slack/balance heuristic | Both are reproducible on fixed inputs and preserve uncovered work. The candidate improves balance in three measured cases but ties unfinished work and can fragment equal-deadline tasks. No universal superiority is claimed. |

## Actual Firestore paths

- profiles/{uid}: owner-only get/create/update of displayName, reminders, createdAt and updatedAt. Deletion/listing denied.
- studyData/{uid}/courses/{id}: owner-only code/title CRUD; studyData/{uid}/tasks/{id}: owner-only title/minutes/priority/deadline CRUD.
- studyWindows/{uid}: private owner-readable free-time windows; callable-only writes with interval/count validation.
- rooms/{id}: authenticated catalog with explicitly synthetic occupancy/timestamps; clients cannot forge reports.
- groupCatalog/{id}: authenticated name/course/capacity/count view without member IDs; server writes only.
- groups/{id}: owner, memberIds, capacity, labels and update time; only current members read and only backend commands write.
- groups/{id}/messages/{id}: current members read; backend author/body/server-time/tombstone writes, stable ID retry.
- groups/{id}/sessions/{id}: current members read; backend proposal/revision/accepted/cancelled state and participants.
- calendars/{uid}: owner-readable accepted intervals; server transactions protect conflicts across groups.
- groups/{id}/timers/{sessionId}: member-readable shared state; backend additionally requires accepted-session participation for commands.
- groups/{id}/timerOperations/{uid_operationId}: server-only operation receipts.
- inboxes/{uid}/items/{eventId}: private durable updates; server-only writes.
- devices/{uid}/tokens/{id}: owner-only token records, never public evidence.

Storage uses groupImages/{groupId}/{uploaderUid}/{imageId}, member-only reads, uploader writes, JPEG/PNG content type and a two-MB maximum. Images are retrieved with authenticated SDK calls instead of exposing bearer download URLs.

Normal/boundary/unauthorized/failure evidence is linked in Backend_Verification.md, Native_Workspace_Verification.md, Paired_Timer_Verification.md and Helper_Evaluation.md. Production Functions/Storage deployment and external service evidence remain pending rather than inferred from the emulator checks.
