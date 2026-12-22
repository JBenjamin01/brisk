# Architecture overview

## Context

```mermaid
flowchart LR
  subgraph Phone A
    A[Brisk app]
  end
  subgraph Phone B
    B[Brisk app]
  end
  A <-- realtime sync --> FS[(Cloud Firestore)]
  B <-- realtime sync --> FS
  A -- anonymous sign-in --> AU[Firebase Auth]
  B -- anonymous sign-in --> AU
  A -. schedules .-> NA[Android notifications]
  B -. schedules .-> NB[Android notifications]
  L[Invitation link] --> HO[Firebase Hosting] -. App Links .-> B
```

There is no custom backend. Each device talks to Firestore directly, protected by security rules,
and schedules its own reminders locally (see [notifications](notifications.md)). Firebase Hosting only
serves the invitation page and the Digital Asset Links file (see [invitations](invitations.md)).

## Layers

The app follows a feature-first structure: each feature has a domain, a data and a presentation layer,
plus an application layer of providers when it needs one. Dependencies point inwards:
presentation → domain ← data.

```mermaid
flowchart TB
  P[Presentation<br/>widgets · controllers] --> D[Domain<br/>entities · rules · repository contracts]
  DA[Data<br/>Firestore · local storage] --> D
```

| Layer | Contains | Depends on |
|---|---|---|
| **Domain** | Immutable entities (`Car`, `StartRecord`, `ServiceRecord`, `ServicePlan`), pure rules (`CarSchedule`, `PlanStatus`, `ReminderPlanner`), repository interfaces. | Dart only — no Flutter, no Firebase. |
| **Data** | Repository implementations (Firestore, in-memory fake), DTO mapping. | Domain, Firebase SDKs. |
| **Application** | Riverpod providers and actions that wire repositories to the UI (where a feature needs them). | Domain, data. |
| **Presentation** | Screens, widgets and their flows. | Domain, application. |

Keeping domain pure means the scheduling rules — the heart of the app — are tested without any
emulator or Firebase.

## Source layout

```
lib/
├─ main.dart                 # entry point, Firebase init, ProviderScope
└─ src/
   ├─ app/                   # MaterialApp, router, theme
   ├─ core/                  # clock, ids, extensions, shared widgets
   ├─ l10n/                  # ARB files (es, en) → generated localizations
   └─ features/
      ├─ cars/               # list, starts, history, car look
      ├─ household/          # create / join, invitations, members, photos
      ├─ maintenance/        # service log, summary, reminder plans
      ├─ reminders/          # notification planning, scheduling, background sync
      ├─ settings/           # language, theme, sounds
      └─ <feature>/{domain,data,application,presentation}
test/                        # mirrors lib/src
```

## Key technical choices

| Concern | Choice | Record |
|---|---|---|
| UI framework | Flutter | [ADR-0002](../adr/0002-use-flutter.md) |
| Shared storage | Cloud Firestore + anonymous Auth | [ADR-0003](../adr/0003-firestore-with-anonymous-auth.md) |
| Reminders | Local notifications + periodic background sync | [ADR-0004](../adr/0004-local-notifications-with-background-sync.md) |
| State management | Riverpod (no code generation) | [ADR-0005](../adr/0005-riverpod-for-state-management.md) |
| Navigation | go_router | — |
| Localization | `flutter gen-l10n` with ARB files | — |
| Photos | Compressed JPEG blobs in Firestore, not Cloud Storage (free Spark plan) | [Data model](data-model.md) |
| Lints | `very_good_analysis` | — |

## Time

All "today" logic goes through an injectable `Clock`, so tests can freeze time. Dates are compared as
**local calendar days**, never as raw 24-hour differences, so a car started at 23:50 is due on the
correct day regardless of the hour.

## Error handling

- Repository methods return futures that throw typed `BriskException`s (`ValidationException`,
  `NotFoundException`, `StorageException`); screens turn them into error states and snackbars.
- Firestore offline writes resolve locally right away and sync when the device is back online.
- Background work (reminder sync, notification buttons) never lets a maintenance read failure stop car
  reminders.
