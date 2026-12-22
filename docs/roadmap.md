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

## v1.1.0 — Make it yours

- Settings screen: language and light / dark theme.
- Notification buttons ("I started it", "Remind me in 1 hour") and an optional heads-up the day before.
- Reminder sounds (bundled CC0 sounds, the phone's, or a custom file), vibration patterns, alarm mode.
- Engine sound when recording a start.

## v1.2.0 — Invitations

- Invitation links that open Brisk with the code filled in (Android App Links), with a web fallback on
  Firebase Hosting.
- QR code on the household screen and a scanner in the join form.

## v1.3.0 — Look

- Car body type and color, drawn as a silhouette on the home screen and in the car detail.
- Photos for the household and each member, compressed on the phone and stored in Firestore.

## v1.4.0 — Maintenance

- Maintenance log per car: kind, date, odometer, cost and note.
- Last time each kind was done, latest odometer reading, log filtered by kind.
- Maintenance reminders every N months and/or N km, with a notification on the due day.

## Later

- Home screen widget with the cars that need starting.
- Spending summary per car from the maintenance costs.
- Export the maintenance log (CSV / PDF).
- iOS build.
- Real-time cancellation via Cloud Functions + FCM (needs the paid Blaze plan).
