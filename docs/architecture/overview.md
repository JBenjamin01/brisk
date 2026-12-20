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
```

There is no custom backend. Each device talks to Firestore directly, protected by security rules,
and schedules its own reminders locally (see [notifications](notifications.md)).

## Layers

The app follows a feature-first structure with three layers per feature. Dependencies point inwards:
presentation → domain ← data.

```mermaid
flowchart TB
  P[Presentation<br/>widgets · controllers] --> D[Domain<br/>entities · rules · repository contracts]
  DA[Data<br/>Firestore · local storage] --> D
```

| Layer | Contains | Depends on |
|---|---|---|
| **Domain** | Immutable entities (`Car`, `Household`, `StartRecord`), pure rules (`CarSchedule`), repository interfaces. | Dart only — no Flutter, no Firebase. |
| **Data** | Repository implementations (Firestore, in-memory fake), DTO mapping. | Domain, Firebase SDKs. |
| **Presentation** | Screens, widgets, Riverpod providers and controllers. | Domain (and data only through providers). |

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
      ├─ household/          # create / join / code / members
      ├─ cars/               # list, start, edit, history
      ├─ reminders/          # notification scheduling, background sync
      └─ settings/
         └─ <feature>/{domain,data,presentation}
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
| Lints | `very_good_analysis` | — |

## Time

All "today" logic goes through an injectable `Clock`, so tests can freeze time. Dates are compared as
**local calendar days**, never as raw 24-hour differences, so a car started at 23:50 is due on the
correct day regardless of the hour.

## Error handling

- Repository methods return futures that throw typed `BriskException`s; controllers turn them into
  UI state (`AsyncValue.error`) and snackbars.
- Firestore offline writes resolve locally right away; sync errors surface through a connectivity banner.
