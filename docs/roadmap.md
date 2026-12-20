# Roadmap

Work is tracked as GitHub issues grouped in milestones. Each milestone ends in a tagged release.

## v0.1.0 — Foundations

- Project scaffold, lints, folder structure.
- CI: format, analyze, test, debug APK on every pull request.
- Domain: `Car`, `StartRecord`, `CarSchedule` with full unit tests.
- Theme and localization (es, en).

## v0.2.0 — Cars, offline

- Home screen sorted by urgency, "I started it" with undo.
- Add / edit / delete car, back-dated starts, history.
- In-memory repository so the app is usable before the backend is connected.

## v0.3.0 — Shared household

- Firebase project, anonymous auth, Firestore repositories.
- Onboarding: create household or join with code.
- Household settings: show / copy / rotate code, members, leave.
- Firestore security rules + emulator tests.

## v0.4.0 — Reminders

- Reminder planner (pure) + notification scheduling.
- WorkManager periodic sync, boot receiver, permission flow.
- Reminder settings (time, on/off).

## v1.0.0 — Release

- Signed release APK built by GitHub Actions on tags.
- App icon, splash screen, store-style screenshots in the README.
- Installation guide for family members.

## Later

- Home screen widget.
- Mileage / driving-time reminders.
- iOS build.
- Real-time cancellation via Cloud Functions + FCM.
