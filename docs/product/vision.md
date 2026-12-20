# Product vision

## Problem

Cars that sit unused for days lose battery charge. In our household the rule is simple — start each
car every few days — but it keeps failing in practice:

- **Fixed alarms drift.** The next start depends on when the car was *actually* started, not on a
  calendar slot. Starting a day late shifts every following date.
- **Calendar events are manual.** Re-creating an event after every start is tedious, so nobody does it.
- **Nobody knows who did it.** Several people share the cars; without a shared record a car is either
  started twice or forgotten.

## Vision

> One glance tells everyone at home which car needs to be started today, and one tap records that it was.

## Target users

| Persona | Needs |
|---|---|
| **Household member** | See what is due, record a start in one tap, get reminded only when something is due. |
| **Household organizer** | Add cars, set the interval per car, invite the rest of the family. |

All users are non-technical. The app must work without creating accounts or passwords.

## Principles

1. **One tap for the common case.** "I started it" is the primary action on every screen.
2. **Schedules follow reality.** Intervals are counted from the last recorded start.
3. **Shared by default.** Every device in the household sees the same state, within seconds.
4. **Works offline.** Garages have bad signal; records sync when the connection returns.
5. **Quiet unless needed.** One notification on the due day, one follow-up if it is overdue.

## Success criteria

- No car goes more than one day past its interval during a month of real use.
- Recording a start takes under three seconds from opening the app.
- Every household member installs the app and joins with a code, without help.

## Out of scope (v1)

- iOS build.
- Mileage or driving-time based reminders.
- Maintenance logs (oil, tyres, services).
- Public distribution through Google Play.
