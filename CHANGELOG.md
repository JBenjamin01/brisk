# Changelog

All notable changes to this project are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/).

## [Unreleased]

## [1.4.0] - 2026-12-22

### Added

- Maintenance log per car: fuel, oil change, brake fluid, coolant, tires, battery, wash, inspection or
  anything else, with the date and, optionally, odometer, cost and a note. Shared with the household;
  a deleted entry can be undone.
- The car detail shows when each kind was last done and the latest odometer reading. The log can be
  filtered by kind.
- Maintenance reminders every N months and/or every N km, counted from the last time. The car detail
  flags what is due or coming up, and a notification arrives on the day a reminder comes due by date.

## [1.3.0] - 2026-12-22

### Added

- Car type and color: pick a body (sedan, hatchback, SUV, pickup, van, motorcycle) and one of 13
  colors. Each car shows its silhouette in that color on the home screen and in its details, so you
  recognize it at a glance.
- Photos for the household and for each member, from the gallery or the front camera. They are
  compressed on the phone before upload, and leaving a household deletes your own.

## [1.2.0] - 2026-12-21

### Added

- Invitation links: **Share invitation** on the household screen sends a link through WhatsApp or any
  app. It opens Brisk with the join code filled in (Android App Links), or a web page with the code
  and install steps when Brisk is not installed.
- Invitation QR code on the household screen, and a scan button in the join form.

## [1.1.0] - 2026-12-21

### Added

- Settings screen (gear icon on the home screen) with language (phone, Español, English) and theme
  (phone, light, dark). The language can also be changed from the welcome screen, and notifications
  follow it.
- Notification buttons: "I started it" records the start without opening the app, and "Remind me in
  1 hour" snoozes the reminder.
- Optional heads-up the day before a car is due.
- Reminder sounds: a car-key chirp by default, four other bundled sounds, the phone's own, or a file
  from the phone (Android 10+).
- Vibration choice (phone default, short, long, insistent, none) and a "Try a reminder" button.
- Alarm mode: reminders for due cars ring like an alarm clock until handled, even on silent, with two
  bundled alarm sounds, the phone's alarm or a file.
- An engine start sound when a start is recorded, replaceable by a file or turned off in Settings.
- Sound credits in [docs/sounds.md](docs/sounds.md); all bundled sounds are CC0.

## [1.0.0] - 2026-12-21

### Added

- App icon: a steering wheel whose top spoke is a power symbol, as an adaptive icon with a themed
  (monochrome) layer.
- Notifications use the Brisk small icon and brand color.
- Branded launch screen, matched by the in-app loading screen so startup has no visual jump.
- README with screenshots and an installation guide for the household.
- Signed release APK: publishing a GitHub release builds the APK with the release key and attaches it
  with its SHA-256 checksum ([docs/releasing.md](docs/releasing.md)).

### Changed

- Release builds fail instead of falling back to the debug key when CI requires release signing.

## [0.4.0] - 2026-12-21

### Added

- Reminders: a notification on the day each car is due, and every following day while it stays overdue.
- Reminders follow the household: starting a car on any phone cancels its pending reminders, while the
  app is open and through a background refresh every ~2 hours when it is closed.
- Reminders survive a device restart.
- Reminders screen: turn reminders on or off, pick the time, allow on-time (exact) reminders.
- A short explanation before Android's notification permission prompt.

### Changed

- The Android app compiles against API 37 (required by the notifications plugin); minimum Android
  version is still 8.0.

### Fixed

- CI caches Gradle and retries the APK build, so Maven Central rate limits no longer fail it.

## [0.3.0] - 2026-12-21

### Added

- Shared households backed by Firebase: cars and starts sync between everyone in the house.
- Anonymous sign-in on first launch, with a retry screen when the device is offline.
- Onboarding to create a household or join one with an 8-character invitation code.
- Household screen: copy or change the invitation code, see members, rename yourself and leave.
- Starts are recorded under the member's display name.
- Firestore security rules with 30 emulator tests run in CI (ADR-0006 covers the client config).

### Changed

- Cars are stored in Cloud Firestore instead of memory, so they survive app restarts.
## [0.2.0] - 2026-12-21

### Added

- Home screen with cars sorted by urgency and a summary of what needs to be started.
- "I started it" action with undo.
- Add, edit and delete cars; interval stepper and validation.
- Car detail with history, back-dated starts and deletion of individual starts.
- `CarRepository` contract with an in-memory implementation (data is not persisted yet).

### Fixed

- Brand color is rendered faithfully instead of a muted brown.
- The undo snackbar dismisses itself after six seconds.

## [0.1.0] - 2026-12-20

### Added

- Product vision, requirements, architecture docs and ADRs 0001–0005.
- Flutter Android app scaffold (`com.jbenjamin01.brisk`, min SDK 26) with `very_good_analysis`.
- CI on every pull request: formatting, analysis, tests with coverage, debug APK.
- Domain model: `Car`, `StartRecord`, input validation and `CarSchedule` (due date, urgency, ordering).
- Material 3 light/dark theme with urgency colors.
- Spanish and English localization; Spanish is the fallback.

[Unreleased]: https://github.com/JBenjamin01/brisk/compare/v1.4.0...HEAD
[1.4.0]: https://github.com/JBenjamin01/brisk/compare/v1.3.0...v1.4.0
[1.3.0]: https://github.com/JBenjamin01/brisk/compare/v1.2.0...v1.3.0
[1.2.0]: https://github.com/JBenjamin01/brisk/compare/v1.1.0...v1.2.0
[1.1.0]: https://github.com/JBenjamin01/brisk/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/JBenjamin01/brisk/compare/v0.4.0...v1.0.0
[0.4.0]: https://github.com/JBenjamin01/brisk/compare/v0.3.0...v0.4.0
[0.3.0]: https://github.com/JBenjamin01/brisk/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/JBenjamin01/brisk/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/JBenjamin01/brisk/releases/tag/v0.1.0
