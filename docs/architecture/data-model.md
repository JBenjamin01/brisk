# Data model

## Firestore collections

```
households/{householdId}
│  name: string
│  joinCode: string            # "K7P2QX9M" — current invitation code
│  createdAt: timestamp
│  createdBy: uid
│
├─ members/{uid}
│     displayName: string      # 1–30 chars
│     joinCode: string         # code used to join (validated by rules)
│     joinedAt: timestamp
│
├─ photos/{photoId}           # "household" or "member_<uid>" (since 1.3.0)
│     data: bytes              # square JPEG, 320 px, at most 100 KiB
│     updatedAt: timestamp
│     updatedBy: uid
│
├─ services/{serviceId}       # maintenance log of every car (since 1.4.0)
│     carId: string
│     kind: string             # fuel | oil | brakeFluid | coolant | tires | battery | wash |
│                              # inspection | other
│     doneAt: timestamp
│     odometerKm: int | null   # 0–2,000,000
│     cost: number | null      # 0–10,000,000, no currency
│     note: string | null      # 1–200 chars; required by the app for "other"
│     by: string               # display name
│     uid: string
│     recordedAt: timestamp
│
├─ servicePlans/{carId_kind}  # maintenance reminder of a car and kind (since 1.4.0)
│     carId: string
│     kind: string
│     everyMonths: int | null  # 1–60
│     everyKm: int | null      # 100–100,000; at least one of the two
│     updatedAt: timestamp
│
└─ cars/{carId}
   │  name: string             # 1–40 chars
   │  intervalDays: int        # 1–60
   │  type: string?            # sedan | hatchback | suv | pickup | van | motorcycle (since 1.3.0)
   │  color: string?           # white | silver | gray | black | red | wine | orange | yellow |
   │                           # green | blue | navy | beige | brown (since 1.3.0)
   │  lastStartedAt: timestamp | null
   │  lastStartedBy: string | null      # display name, denormalized
   │  lastStartId: string | null
   │  createdAt: timestamp
   │
   └─ starts/{startId}
         startedAt: timestamp
         startedBy: string     # display name
         uid: string
         recordedAt: timestamp # when it was entered (differs for back-dated starts)

joinCodes/{code}
   householdId: string         # lookup table, readable one document at a time
```

### Why this shape

- **Photos live in Firestore, not Cloud Storage.** Storage needs the paid Blaze plan; a 320 px JPEG
  is 20–60 KiB, well under the 1 MiB document limit, and syncs offline like everything else. They sit
  in their own documents so listing members or the household never downloads them. Leaving a
  household deletes your photo in the same batch.

- **`services` is one household-level collection, not a sub-collection per car.** A single
  listener gives the car screens and, later, the maintenance reminders everything they need, without
  one query per car or a composite index. A family logs a few entries a month, so the whole log stays
  small. Entries are immutable: a mistake is deleted (with undo) and logged again.
- **Plans are counted from the log, not stored as due dates.** A plan only keeps its intervals; the
  next due day and the kilometers left are computed from the latest entry of that kind and the car's
  highest odometer reading. Logging or deleting an entry moves the due date without touching the plan.
  The id `carId_kind` keeps one plan per car and kind.

- **`type` and `color` are names, not pixels.** The app draws the silhouette and maps each color name to
  a shade, so the look can be refined without migrating data. Both are optional, so cars written by
  older versions keep working, and older versions ignore them.

- **`starts` is a sub-collection, not an array.** History grows without bound; an array would
  eventually hit Firestore's 1 MiB document limit and forces read-modify-write on every start.
- **`lastStartedAt` is denormalized on the car.** The home screen needs only the `cars` collection —
  one listener, no joins. A batched write updates the car and adds the start record atomically.
- **`joinCodes` lookup table.** Lets a device find a household from a code without being able to list
  households. Rotating a code replaces this document and the household's `joinCode`.

## Domain entities

```dart
class Car {
  final String id;
  final String name;
  final int intervalDays;
  final DateTime? lastStartedAt;
  final String? lastStartedBy;
  final CarType type;    // sedan when missing
  final CarColor color;  // silver when missing
}

class StartRecord {
  final String id;
  final DateTime startedAt;
  final String startedBy;
}

class ServiceRecord {
  final String id;
  final String carId;
  final ServiceKind kind;
  final DateTime doneAt;
  final String by;
  final int? odometerKm;
  final double? cost;
  final String? note;
}

enum CarUrgency { overdue, dueToday, upcoming, neverStarted }
```

`CarSchedule` (pure) computes `dueDate`, `daysLeft`, `urgency` and progress for a car at a given clock time.

## Write operations

| Action | Writes |
|---|---|
| Record start | Batch: create `starts/{id}`; update car `lastStartedAt`, `lastStartedBy`, `lastStartId` **only if newer** than the current value. |
| Undo start | Batch: delete `starts/{id}`; restore the car's previous `last*` fields. |
| Delete car | Batch: delete the car's `starts`, `services` and `servicePlans` documents, then the car. |
| Set reminder | Set `servicePlans/{carId_kind}` (create or replace); removing it deletes the document. |
| Log service | Create `services/{id}`. Undo of a delete writes it back with the same id. |
| Rotate code | Batch: delete old `joinCodes/{old}`, create `joinCodes/{new}`, update household `joinCode`. |

## Local storage (device only)

`shared_preferences`: current `householdId`, display name, reminder time, reminders enabled,
last scheduled notification ids.
