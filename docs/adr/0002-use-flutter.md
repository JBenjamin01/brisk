# 2. Use Flutter for the mobile app

- Status: accepted
- Date: 2026-12-20

## Context

The first target is Android, distributed as an APK to a few family phones. iOS is not required now
but may be later. Options considered:

| Option | Pros | Cons |
|---|---|---|
| Kotlin + Jetpack Compose | Native, first-class Android APIs. | Android only; an iOS version would be a rewrite. |
| React Native | JavaScript ecosystem. | Notification and background-task libraries are less consistent; heavier native setup. |
| **Flutter** | One codebase for Android and iOS, mature Firebase plugins, fast UI iteration, strong testing tools. | Larger APK; platform features go through plugins. |

## Decision

Use Flutter (stable channel) with Dart 3.

## Consequences

- An iOS build later needs mostly configuration, not new code.
- Background work and notifications depend on plugins (`workmanager`, `flutter_local_notifications`);
  their versions are pinned and covered by manual test notes in each release.
- APK size around 20 MB is acceptable for this audience; split-per-ABI builds reduce it.
