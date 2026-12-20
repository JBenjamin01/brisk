# 5. Riverpod for state management and dependency injection

- Status: accepted
- Date: 2026-12-20

## Context

The app needs reactive streams from Firestore, dependency injection for testing (fake repositories,
frozen clock) and a small amount of UI state.

| Option | Notes |
|---|---|
| `setState` + `InheritedWidget` | Too manual once streams and DI are involved. |
| BLoC | Robust but verbose for an app this size. |
| **Riverpod** | Compile-safe providers, first-class `StreamProvider`/`AsyncNotifier`, overrides make testing trivial. |

## Decision

Use `flutter_riverpod` without code generation. Providers are declared next to the feature that owns
them. Tests use `ProviderContainer` / `ProviderScope(overrides: ...)` to swap repositories and the clock.

## Consequences

- No `build_runner` step; the toolchain stays simple.
- Every external dependency (Firestore, notifications, preferences, clock) is reached through a provider,
  so every screen can be widget-tested with fakes.
