# 3. Cloud Firestore with anonymous authentication

- Status: accepted
- Date: 2026-12-20

## Context

Every phone in the household must see the same data within seconds, work offline in a garage, and cost
nothing to run. Family members should not create accounts.

| Option | Notes |
|---|---|
| Local only (SQLite) | Simplest, but each phone would hold its own record — the core problem stays unsolved. |
| Custom backend | Full control, but needs hosting, maintenance and money. |
| Supabase | Postgres + realtime; offline support on mobile is limited. |
| **Firestore** | Realtime listeners, built-in offline cache and queued writes, security rules, generous free tier. |

## Decision

Use Cloud Firestore for shared data and Firebase Authentication with **anonymous** sign-in. A household
is joined through an 8-character code; membership is a document under the household, checked by
security rules.

## Consequences

- No passwords or emails to manage; onboarding is "type your name, enter the code".
- Reinstalling the app creates a new anonymous user; the person rejoins with the code. Acceptable for v1.
- Security relies entirely on rules, so rules get their own emulator test suite.
- Vendor lock-in to Firebase is contained behind repository interfaces in the domain layer.
