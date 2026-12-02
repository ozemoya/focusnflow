# Architecture and trust boundaries

Planned layers: Flutter screen -> feature state -> repository -> Firebase SDK / authenticated callable function -> Firestore / Storage. Snapshot listeners return server state through the repository. Firebase Auth supplies UID; typed IDs never establish identity or permission.

Profile/availability is private by default. Group data is member-readable. Membership, accepted schedules and shared timer state are server-authoritative; clients request transitions rather than editing protected aggregates. Firestore rules and Storage rules must deny unauthorized operations independently of visible UI controls.

Implemented profile slice: deployed firestore.rules permits only owner direct get/create/update with the small schema in security/README.md. Flutter uses a server-only read and a transaction preserving createdAt; the editor observes account state, clears private fields on sign-out and reports save success only after acknowledgment. Seven emulator and seven live JavaScript checks cover the rule boundary. Native editor integration, group/availability policies and realtime synchronization remain open.

Timers store phase, server anchor, remaining milliseconds, version and last operation identity. Clients interpolate display only; reconnect and lifecycle resume reread server state. Transactions reject stale revisions and make duplicate operation IDs safe. The final implementation must document clock-offset handling rather than assuming device clocks agree.

Firestore indexes are planned for room filters, memberships, group message ordering and sessions by participant/date; exact deployed indexes remain to be verified. Concurrency tests need two accounts/devices and repeatable seeded demo records.

External API decision: use Firebase SDKs and Google authentication; no unrelated commercial data API is needed for the initial scope. Occupancy events are explicitly synthetic. The bounded helper runs on permitted task/availability inputs without sending sensitive academic content to an external AI service.

Before cloud provisioning, review billing prerequisites for Functions and Storage. Do not enable a paid plan or change account permissions as part of planning. Never commit service-account files, passwords, notification tokens, private student data, or signing keys.

## Implemented collaboration architecture (December 2)

Flutter StudyApi invokes authenticated Cloud Functions commands. The backend service runs transactions through a narrow injected store. Clients cannot mutate member lists, messages, accepted schedules, calendars or timer state directly. Functions update an authenticated public catalog separately from member-only group records. Session acceptance reads every participant calendar and published private free-time windows before writing; competing acceptance serializes through shared calendar documents, including across groups. Timers use server milliseconds, an anchor, remaining duration, revision and per-user stable operation receipts. The client samples server time and labels unconfirmed cached/clock state.

Chat writes use a stable message ID, server time and a tombstone for deletion. The UI retains a failed draft and retries the same ID until edited. Group image paths are read through the authenticated Storage SDK rather than publishing bearer download URLs. Two Firestore triggers create deduplicated private inbox entries and attempt FCM delivery; inbox durability is separate from push transport. Required cloud deployments and console evidence remain explicitly tracked in Completion_Status.md.
