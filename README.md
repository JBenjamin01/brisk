<p align="center">
  <img src="docs/assets/icon.png" width="112" alt="Brisk icon: a steering wheel whose top spoke is the power symbol">
</p>

<h1 align="center">Brisk</h1>

<p align="center">
  <strong>Keep every car in the household battery-healthy and well maintained.</strong><br>
  Brisk tracks when each vehicle was last started, tells the whole family when the next start is due,
  and keeps a shared log of fuel, oil changes and every other service.
</p>

<p align="center">
  <a href="https://github.com/JBenjamin01/brisk/actions/workflows/ci.yml"><img src="https://github.com/JBenjamin01/brisk/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://github.com/JBenjamin01/brisk/releases/latest"><img src="https://img.shields.io/github/v/release/JBenjamin01/brisk" alt="Latest release"></a>
  <img src="https://img.shields.io/badge/platform-Android%208%2B-3DDC84" alt="Android 8+">
  <img src="https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter" alt="Flutter 3.50">
  <a href="LICENSE"><img src="https://img.shields.io/github/license/JBenjamin01/brisk" alt="MIT license"></a>
</p>

<p align="center">
  <a href="https://github.com/JBenjamin01/brisk/releases/latest"><strong>Download the latest APK</strong></a>
  ·
  <a href="#install">Install guide</a>
  ·
  <a href="docs/README.md">Documentation</a>
</p>

<p align="center">
  <img src="docs/assets/screenshots/home.png" width="200" alt="Home: cars sorted by urgency, each drawn in its own shape and color">
  <img src="docs/assets/screenshots/car-detail.png" width="200" alt="Car detail: status and the last time each service was done">
  <img src="docs/assets/screenshots/maintenance-reminder.png" width="200" alt="Maintenance log of oil changes with its reminder">
  <img src="docs/assets/screenshots/household.png" width="200" alt="Household with its photo, invitation code and members">
</p>

## Why

A car that sits for too long drains its battery. With several cars and several drivers, nobody
remembers who started which one, or when. The same goes for the oil change, the inspection or the last
time someone filled the tank. Brisk keeps those answers in one place that the whole household shares.

## Features

### Starts

- **Urgency at a glance.** Cars are sorted by what needs attention first: overdue, due today, then
  upcoming.
- **One tap to log a start.** "I started it" resets the schedule, with undo. Missed one? Record a start
  at another time.
- **Recognize each car instantly.** Pick its body (sedan, hatchback, SUV, pickup, van, motorcycle) and
  one of 13 colors, and Brisk draws it.

### Maintenance

- **Shared log.** Fuel, oil change, brake fluid, coolant, tires, battery, wash, inspection or anything
  else, with the date and, if you want, odometer, cost and a note.
- **Last time, at a glance.** Each car shows when every kind was last done ("2 months ago") and its
  current odometer reading. The full log filters by kind.
- **Reminders by time or distance.** Every N months, every N km, or both, counted from the last time.
  The car flags what is due or coming up, and a notification arrives on the day.

### Household

- **One household, many phones.** Everyone sees the same cars, starts and services, in real time.
- **Invite with a link or a QR code.** Share an invitation through WhatsApp or any app, or show a QR
  code to scan. It opens Brisk with the code filled in, or a page explaining how to install it.
- **Faces, not just names.** A photo for the household and one for each member.
- **No accounts.** Anonymous sign-in. The household code is the only thing you share.

### Reminders that just work

- **On time, even with the app closed.** A notification on the day a car is due, at the hour you
  choose, with **I started it** and **Remind me in 1 hour** buttons right in the notification.
- **They follow the household.** When someone else starts the car, your reminders update.
- **Alarm mode.** A due car can ring like an alarm clock until someone handles it, even on silent.
- **Optional heads-up** the day before.

### Make it yours

- **Spanish and English**, light and dark theme: follow the phone or pick them in Settings.
- **Your sound, your vibration.** A car-key chirp by default, other bundled sounds or one from your
  files. Pick the vibration and try it on the spot.
- **Vroom.** Recording a start plays an engine starting (or your own sound, or nothing).

<p align="center">
  <img src="docs/assets/screenshots/maintenance.png" width="200" alt="Maintenance at a glance, with badges for what is due">
  <img src="docs/assets/screenshots/reminders.png" width="200" alt="Reminder settings: time, sound, alarm mode, vibration">
  <img src="docs/assets/screenshots/home-dark.png" width="200" alt="Home screen in the dark theme">
</p>

## Install

1. On the Android phone (Android 8 or newer), open the
   [latest release](https://github.com/JBenjamin01/brisk/releases/latest) and download the `.apk` file.
2. Open it. If Android asks, allow your browser or file manager to **install unknown apps**, then tap
   **Install**.
3. Open Brisk and enter your name:
   - **First person in the family:** choose **Create** and name the household. Then, on the household
     screen (the people icon), tap **Share invitation** or show the **QR code**.
   - **Everyone else:** open the invitation link, scan the QR code, or choose **Join** and type the code.
4. Allow notifications when Brisk asks. For reminders right on time, turn on **On-time reminders** on
   the reminders screen (the bell icon).

Updates install over the previous version and keep your household and cars. Every release is signed
with the same key and lists the APK's SHA-256 so you can check the download.

## Privacy

Brisk stores only what the household enters: a display name per member, the cars, their starts and
maintenance log, and optional photos. It has no email, phone number, contacts or location. Photos are
re-encoded on the phone before upload, which strips their metadata. Security rules let only members
read or write a household's data. Details are in the [security model](docs/architecture/security.md).

## How it works

There is no custom backend. Each phone syncs directly with Cloud Firestore, protected by security rules,
and schedules its own notifications.

```mermaid
flowchart LR
  subgraph Phone["Each phone"]
    UI[Flutter UI] --> P[Riverpod providers]
    P --> D[Domain<br/>pure rules]
    P --> R[Repositories]
    P --> N[Local notifications]
    W[WorkManager<br/>every ~2 h] --> R
    W --> N
  end
  R <-- realtime sync, offline cache --> FS[(Cloud Firestore)]
  P -- anonymous sign-in --> AU[Firebase Auth]
  L[Invitation link] --> H[Firebase Hosting<br/>App Links + web page] -. opens .-> UI
```

- **Pure domain.** Due dates, urgency, maintenance plans and the reminder plan are plain Dart functions
  of the data and an injectable clock, so the core of the app is unit-tested without Firebase.
- **Offline first.** Writes land in Firestore's local cache right away and sync when the phone is back
  online. A start recorded from a notification while offline is queued the same way.
- **Reminders without push.** Each phone plans its notifications from the shared data and re-plans them
  whenever it changes, on boot and from a periodic background task. That keeps Brisk on Firebase's free
  plan ([ADR-0004](docs/adr/0004-local-notifications-with-background-sync.md)).

### Project structure

```
lib/src/
├─ app/            # MaterialApp, router, theme
├─ core/           # clock, calendar helpers, ids, errors
├─ l10n/           # ARB files (es, en)
└─ features/
   ├─ cars/        # list, starts, history, car look
   ├─ household/   # create / join, invitations, members, photos
   ├─ maintenance/ # service log, at-a-glance summary, reminder plans
   ├─ reminders/   # notification planning, scheduling, background sync
   └─ settings/    # language, theme, sounds
      └─ <feature>/{domain, data, application, presentation}
test/              # mirrors lib/src
firestore.rules    # security rules
firestore-tests/   # emulator tests for the rules
hosting/           # invitation web page and Digital Asset Links
```

## Tech stack

| | |
|---|---|
| App | Flutter · Dart 3 · Material 3 |
| State / DI | Riverpod |
| Navigation | go_router (incl. App Links for invitations) |
| Backend | Cloud Firestore · Firebase Auth (anonymous) · Firebase Hosting |
| Reminders | flutter_local_notifications · WorkManager |
| Media | image_picker · image (on-device compression) · qr_flutter · mobile_scanner · audioplayers |
| Quality | very_good_analysis · unit, widget and security-rules tests · GitHub Actions |
| Releases | Signed APK built and attached by CI on every tag |

## Development

Requirements: Flutter 3.50 (stable), JDK 17+ and the Android SDK. The Firestore emulator for the rules
tests needs Node.js and JDK 25.

```bash
git clone https://github.com/JBenjamin01/brisk.git
cd brisk
flutter pub get
flutter run
```

| Task | Command |
|---|---|
| Static analysis | `flutter analyze --fatal-infos` |
| Format | `dart format .` |
| Unit and widget tests | `flutter test` |
| Security rules tests | `cd firestore-tests && npm ci && npm run test:emulator` |
| Release APK | `flutter build apk --release` (signing: see [releasing](docs/releasing.md)) |

The Firebase client configuration is committed on purpose: it identifies the project but grants nothing
by itself ([ADR-0006](docs/adr/0006-commit-firebase-client-config.md)). Every pull request runs format,
analysis, tests, the rules tests and a debug build in CI.

## Documentation

Product, architecture and decision records live in [docs/](docs/README.md):

- [Architecture overview](docs/architecture/overview.md), [data model](docs/architecture/data-model.md)
  and [security model](docs/architecture/security.md)
- How [reminders](docs/architecture/notifications.md) and [invitations](docs/architecture/invitations.md)
  work
- [Decision records](docs/adr/README.md) and the [roadmap](docs/roadmap.md)
- [Sounds](docs/sounds.md): the bundled CC0 sounds and their sources

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)
