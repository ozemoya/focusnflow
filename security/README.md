# Local Firestore security checks

Run `npm ci` then `npm test` in this directory with Node and Java 21 installed. The command starts only Firestore on loopback port 8185, uses the fictional `demo-focusnflow` project and shuts the emulator down afterward. It does not deploy rules, provision cloud resources or use a billing account. The suite refuses an unexpected project ID.

The initial `/profiles/{authUid}` schema allows exactly `displayName` (1â€“80 characters, not all whitespace), `reminders` (boolean), `createdAt` and `updatedAt` (server timestamps). Creation time cannot change. Identity comes from the authenticated UID and document path, never a client-supplied owner field. Only the owner can get, create or update a profile. Listing and deletion are denied; account deletion will need a separately designed cleanup flow. Roles, membership and contact/course/availability fields are not accepted by this initial schema.

Unlisted paths remain denied. The current rules additionally cover authenticated room/catalog reads, member-only collaboration reads, owned courses/tasks, private free-time/calendar/inbox reads and private device tokens. Protected collaboration writes remain backend-only. Twelve rule-emulator cases cover the current rules; see ../docs/Implementation_Decisions.md for the schema. These rules are deployed to the dedicated focusnflow-myles-eziz project. The Flutter Study profile editor reads from the server and writes through an owner-checked transaction. This remains a narrow foundation; group and availability policies are not implemented.

The tests use fictional identities and the real local Firestore rules engine. Mock authentication contexts prove rule decisions, not successful Firebase sign-in or production configuration.

References: [Firebase rules testing](https://firebase.google.com/docs/rules/unit-tests) and [field access restrictions](https://firebase.google.com/docs/firestore/security/rules-fields).

## Optional live authentication check

`auth-smoke.mjs` is separate from `npm test`: it contacts the real dedicated Firebase project. In PowerShell, set `$env:FOCUSNFLOW_LIVE_AUTH_TEST='yes'`, then run `node auth-smoke.mjs`. Without that explicit opt-in it refuses to run. It also checks the expected project ID and Android package before making requests.

The check uses a random fictional @example.invalid address and a random password held only in memory. It verifies the five-character password boundary, account creation, invalid/valid login, refresh identity and deletion. A finally block attempts to delete only the newly created account using its own returned token; a final sign-in check confirms the deleted account is denied. It sends no email, stores no credentials and prints only safe check results. If cleanup fails, stop and investigate the private run; do not broadly delete project accounts. Transport failure before the server's creation response is received can leave a disposable account requiring manual investigation.

These are live REST results, not native Flutter installation or restored-session evidence. See [Firebase's Auth REST reference](https://firebase.google.com/docs/reference/rest/auth). Email/password provider activation is declared in firebase.json and was deployed separately with the official CLI's `deploy --only auth` command. No billing or other provider configuration was requested.

## Optional live profile check

Set `$env:FOCUSNFLOW_LIVE_PROFILE_TEST='yes'` and run `node profile-smoke.mjs` from this directory. It refuses an emulator or unexpected project. It creates two disposable fictional Auth accounts and exercises owner create/read/update, the 80/81-character boundary, role injection denial, list denial, other-account read/write denial and anonymous denial against deployed rules. Denials must be permission-denied errors. Cleanup uses the existing authorized CLI owner session only to delete the exact generated profile paths and verify absence, then deletes the generated Auth accounts. It never prints passwords or tokens. Inspect any cleanup failure privately before proceeding.

This is a JavaScript SDK/backend check, not evidence of native Dart repository execution. See [increment 12](../docs/Increment_12_Status.md) for results and limitations.
