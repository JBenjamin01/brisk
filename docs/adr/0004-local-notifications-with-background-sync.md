# 4. Local notifications with periodic background sync

- Status: accepted
- Date: 2026-12-20

## Context

Reminders must reach every member on the due day and should stop once someone starts the car.

| Option | Notes |
|---|---|
| Firebase Cloud Messaging from Cloud Functions | Real-time and accurate, but Functions require the paid Blaze plan. |
| Client sends FCM to other devices | Requires a server key on devices — insecure. |
| **Local scheduled notifications + periodic sync** | Free, works offline, no server; cancellation can lag by the sync period. |

## Decision

Each device computes its own reminder plan from the cars it knows about and schedules local
notifications. The plan is re-applied on every data change while the app is open, on boot, and by a
WorkManager task roughly every two hours.

## Consequences

- Zero infrastructure and no cost.
- Worst case: a member is reminded about a car started in the last ~2 hours. Documented in the UI.
- Planning logic is pure and unit tested; only the thin "apply" step touches the plugin.
- Moving to FCM later only replaces the trigger, not the planner.
