<p align="center">
  <img src="docs/assets/icon.png" width="112" alt="Brisk icon: a steering wheel whose top spoke is the power symbol">
</p>

<h1 align="center">Brisk</h1>

<p align="center">
  Keep every car in the household battery-healthy.<br>
  Brisk tracks when each vehicle was last started, tells the whole family when the next start is due,
  and resets the schedule from the moment someone actually does it.
</p>

<p align="center">
  <a href="https://github.com/JBenjamin01/brisk/actions/workflows/ci.yml"><img src="https://github.com/JBenjamin01/brisk/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://github.com/JBenjamin01/brisk/releases/latest"><img src="https://img.shields.io/github/v/release/JBenjamin01/brisk" alt="Latest release"></a>
  <img src="https://img.shields.io/badge/platform-Android%208%2B-3DDC84" alt="Android 8+">
  <a href="LICENSE"><img src="https://img.shields.io/github/license/JBenjamin01/brisk" alt="MIT license"></a>
</p>

<p align="center">
  <img src="docs/assets/screenshots/home.png" width="200" alt="Home: cars sorted by urgency">
  <img src="docs/assets/screenshots/car-detail.png" width="200" alt="Car detail with its start history">
  <img src="docs/assets/screenshots/household.png" width="200" alt="Household with its invitation code">
  <img src="docs/assets/screenshots/reminders.png" width="200" alt="Reminder settings">
</p>

## Why

A car that sits for too long drains its battery. With several cars and several drivers, nobody
remembers who started which one, or when. Brisk keeps that answer in one shared place.

## Features

- **Urgency at a glance.** Cars are sorted by what needs attention first: overdue, due today, then upcoming.
- **One tap to log a start.** "I started it" resets the schedule, with undo. Missed one? Record a start
  at another time.
- **Recognize each car at a glance.** Pick its type (sedan, hatchback, SUV, pickup, van, motorcycle) and
  color, and Brisk draws it.
- **Shared by the household.** Create a household and invite the family with a short code. Everyone sees
  the same cars and who started them, in real time.
- **Reminders that just work.** A notification on the day a car is due, at the time you choose, even when
  the app is closed. They update when someone else starts the car.
- **Maintenance log.** Fuel, oil changes, brake fluid, tires, inspection and more for each car, with
  date and, if you want, odometer, cost and a note. Shared with the household. See when each was last
  done, and set reminders every N months or N km.
- **Faces, not just names.** A photo for the household and one for each member.
- **Invite with a link or a QR code.** Share an invitation through WhatsApp or any app, or show a QR code
  to scan; it opens Brisk with the code filled in, or a page explaining how to install it.
- **No accounts.** Anonymous sign-in; the household code is the only thing you share.
- **Spanish and English**, light and dark theme: follow the phone or pick them in Settings.
- **Your sound, your vibration.** A car-key chirp by default, other bundled sounds or one from your files;
  pick the vibration and try it on the spot.
- **Alarm mode.** When a car is due, the reminder can ring like an alarm clock until someone handles it,
  even with the phone on silent.
- **Vroom.** Recording a start plays an engine starting (or your own sound, or nothing).

## Install

1. On the Android phone, open the [latest release](https://github.com/JBenjamin01/brisk/releases/latest)
   and download the `.apk` file.
2. Open it. If Android asks, allow your browser or file manager to **install unknown apps**, then tap
   **Install**.
3. Open Brisk and enter your name:
   - **First person in the family:** choose **Create** and name the household. Share the invitation code
     from the household screen (the people icon).
   - **Everyone else:** choose **Join** and type that code.
4. Allow notifications when Brisk asks. For reminders right on time, turn on **On-time reminders** in
   the reminders screen (the bell icon).

Updates install over the previous version, keeping your household and cars.

## Tech stack

| | |
|---|---|
| App | Flutter · Dart 3 · Material 3 |
| State / DI | Riverpod |
| Navigation | go_router |
| Backend | Cloud Firestore · Firebase Auth (anonymous) |
| Reminders | flutter_local_notifications · WorkManager |
| Quality | very_good_analysis · unit & widget tests · Firestore rules tests · GitHub Actions |

## Getting started

Requirements: Flutter ≥ 3.50 (stable), JDK 17, Android SDK 35+.

```bash
git clone https://github.com/JBenjamin01/brisk.git
cd brisk
flutter pub get
flutter test
flutter run
```

## Documentation

Product, architecture and decision records live in [docs/](docs/README.md). See the
[roadmap](docs/roadmap.md) for what is planned next.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)
