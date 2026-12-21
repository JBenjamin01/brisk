# Contributing to Brisk

Thanks for your interest! This guide explains how work flows through the repository.

## Prerequisites

- Flutter (stable channel, see `.flutter-version` / `pubspec.yaml` for the minimum)
- JDK 17
- Android SDK (API 35+)

```bash
flutter pub get
flutter test
flutter run
```

## Workflow

1. Pick or open an issue. Every change starts from an issue.
2. Create a branch from `main`:

   | Prefix | Use |
   |---|---|
   | `feat/` | New functionality |
   | `fix/` | Bug fixes |
   | `docs/` | Documentation only |
   | `test/` | Tests only |
   | `refactor/` | Code changes without behaviour changes |
   | `ci/` | Workflows and build configuration |
   | `chore/` | Tooling and maintenance |

3. Commit using [Conventional Commits](https://www.conventionalcommits.org/):

   ```
   <type>(<optional scope>): <imperative summary>

   <optional body explaining why>

   Closes #<issue>
   ```

   Types: `feat`, `fix`, `docs`, `style`, `refactor`, `perf`, `test`, `build`, `ci`, `chore`.
   Scopes match features: `cars`, `household`, `reminders`, `settings`, `ui`, `l10n`, `core`.

4. Open a pull request against `main` and fill in the template. CI must pass.
5. Pull requests are merged with a merge commit; the branch is deleted afterwards.

## Code standards

- `dart format .` — formatting is enforced in CI.
- `flutter analyze` — must report no issues (`very_good_analysis` rules).
- Domain code stays free of Flutter and Firebase imports.
- New behaviour comes with tests. Domain logic targets ≥ 90 % coverage.
- User-facing strings live in `lib/src/l10n/*.arb`, never hard-coded in widgets.

## Firestore security rules

Rules live in `firestore.rules` and are tested against the local emulator (Node 22 and JDK 25):

```bash
cd firestore-tests
npm ci
npm run test:emulator
```

Any rules change must come with tests in `firestore-tests/rules.test.js`.

## Architecture changes

Significant technical decisions get an ADR in `docs/adr/` in the same pull request.

## Releases

Maintainers tag `vX.Y.Z` on `main` after updating `CHANGELOG.md` and publish a GitHub Release; CI
builds the signed APK and attaches it. See [docs/releasing.md](docs/releasing.md).
