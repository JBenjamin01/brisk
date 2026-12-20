# Brisk

Keep every car in the household battery-healthy. Brisk tracks when each vehicle was last started,
tells the whole family when the next start is due, and resets the schedule from the moment someone
actually does it.

> Work in progress — see the [roadmap](docs/roadmap.md).

## Tech stack

| | |
|---|---|
| App | Flutter · Dart 3 · Material 3 |
| State / DI | Riverpod |
| Navigation | go_router |
| Backend | Cloud Firestore · Firebase Auth (anonymous) |
| Reminders | flutter_local_notifications · WorkManager |
| Quality | very_good_analysis · unit & widget tests · GitHub Actions |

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

Product, architecture and decision records live in [docs/](docs/README.md).

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)
