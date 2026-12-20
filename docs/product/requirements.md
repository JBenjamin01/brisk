# Requirements

Priorities use MoSCoW: **M**ust, **S**hould, **C**ould.

## User stories

### Household

| ID | Story | Priority |
|---|---|---|
| US-01 | As a new user, I enter my name and create a household, so the family has a shared space. | M |
| US-02 | As a family member, I join an existing household with a short code, so I see the same cars. | M |
| US-03 | As a member, I can view and copy the household code, so I can invite others. | M |
| US-04 | As an organizer, I can rotate the code, so old invitations stop working. | S |
| US-05 | As a member, I can leave the household. | S |

### Cars

| ID | Story | Priority |
|---|---|---|
| US-10 | As a member, I add a car with a name and an interval in days (default 3). | M |
| US-11 | As a member, I see every car sorted by urgency, with how many days are left or overdue. | M |
| US-12 | As a member, I tap "I started it" and the schedule restarts from now. | M |
| US-13 | As a member, I can undo an accidental start within a few seconds. | M |
| US-14 | As a member, I can record a start at a past date and time ("yesterday evening"). | M |
| US-15 | As a member, I see who started each car and when, with a short history. | S |
| US-16 | As a member, I can rename a car, change its interval or delete it. | M |

### Reminders

| ID | Story | Priority |
|---|---|---|
| US-20 | As a member, I get a notification on the day a car is due, at a time I choose. | M |
| US-21 | As a member, I get a follow-up notification when a car is overdue. | S |
| US-22 | As a member, I do not get notified for a car someone else already started. | S |
| US-23 | As a member, I can turn reminders off on my device. | M |

### Other

| ID | Story | Priority |
|---|---|---|
| US-30 | As a user, the app follows my phone's language (Spanish or English). | S |
| US-31 | As a user, the app follows the system light/dark theme. | S |
| US-32 | As a user, I see a home screen widget with the next car due. | C |

## Functional rules

- **Due date.** `due = startOfLocalDay(lastStartedAt) + intervalDays`. A car is *due today* when
  `due == today`, *overdue* when `due < today`. A car never started is treated as overdue.
- **Ordering.** Overdue first (most overdue on top), then due today, then by days left; ties by name.
- **Interval.** Whole days, 1–60.
- **Name.** 1–40 characters, trimmed.
- **History.** Every start is stored. The UI shows the latest 15.
- **Household code.** 8 characters from an unambiguous alphabet (no `0/O`, `1/I/L`), shown as `XXXX-XXXX`.

## Non-functional requirements

| Area | Requirement |
|---|---|
| Platform | Android 8.0 (API 26) and newer. |
| Sync | A start recorded on one device is visible on others in < 5 s when online. |
| Offline | All actions work offline and sync automatically later. |
| Privacy | No email, phone number or location collected. Only the display name each member chooses. |
| Security | Household data is readable and writable only by its members (enforced by Firestore rules). |
| Accessibility | 48 dp touch targets, TalkBack labels, contrast ≥ 4.5:1, supports system font scaling. |
| Quality | Domain logic ≥ 90 % test coverage; CI blocks merges on lint, format or test failures. |
| Cost | Runs on Firebase's free Spark plan. |
