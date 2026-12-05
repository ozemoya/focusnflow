# Analytics funnel verification — December 3, 2026

Project: focusnflow-myles-eziz. Property: 567185477. Billing remains disabled.

## Resolved

The real feature events had been collected on Android but were waiting in the normal batch queue. Temporary official Android Analytics diagnostic mode triggered upload of the queued batches; the native measurement service reported successful HTTP 204 upload at approximately 8:25 PM Eastern. Debug mode was then disabled and the normal connected app restarted.

The live Realtime report subsequently showed these actual counts in its current 30-minute window:

| Event | Observed count |
| --- | ---: |
| discover_groups | 3 |
| join_group | 5 |
| accept_session | 3 |

These represent disclosed synthetic local collaboration workflows, not human participant counts or funnel conversion totals. Multiple joins can occur in one test installation. No data was manually injected through Measurement Protocol, edited in the dashboard or invented in a screenshot. The events were produced by real successful app navigation and commands. Private SDK evidence: preview-qa/analytics-upload-accepted.log; native real-action test: integration_test/analytics_actions_device_test.dart.

## Saved configuration

[Open the actual funnel](https://analytics.google.com/analytics/web/?authuser=2&hl=en#/analysis/a418437394p567185477/edit/EwcYRA8vTeKNHGxpe_kp9A).

All three steps now explicitly use the Event name dimension with exactly-matches filters: discover_groups → join_group → accept_session, indirectly ordered in a closed funnel. No segment comparison or extra filter is applied. Custom date range is fixed at December 2–3, 2026; it replaces the moving Today preset so the validation run stays included after midnight. Future validation runs need their own appropriate dates.

The exact match avoids counting similarly named events. The date correction prevents later exclusion of this run. Neither change is presented as proof that the original substring condition prevented today's valid events from matching.

## Remaining verification

The exploration still showed No data available at the last processed-result check. An accepted upload and independent event counts do not prove the number of users who completed an ordered funnel. Keep that result open until the actual exploration renders numeric steps. Google documents processing delays for reports and Explorations; a delay is a possible explanation, not evidence of unobserved results.

Official references: [Android diagnostic upload mode](https://firebase.google.com/docs/analytics/debugview) and [confirm collection / processing](https://support.google.com/analytics/answer/9333790?hl=en). Debug/test events must remain disclosed. No data filter was disabled and no paid export/service was enabled.

## December 5 access check

The chat browser could open Analytics, but the saved property link displayed “Missing permissions” and “You do not have access to the account or property.” Dismissing that dialog led to a different property; it was not used as FocusNFlow evidence. No access request, permission change, funnel edit or data change was made. This is an account/session access limitation, not proof that the saved funnel is empty or that the project owner lost access. Processed FocusNFlow funnel totals remain unverified until the appropriate account session can open property 567185477.
