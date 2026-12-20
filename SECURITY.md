# Security policy

## Supported versions

Only the latest release receives fixes.

## Reporting a vulnerability

Please **do not open a public issue** for security problems. Use
[GitHub private vulnerability reporting](https://github.com/JBenjamin01/brisk/security/advisories/new)
instead. Include steps to reproduce and the affected version.

You can expect an acknowledgement within a few days. Once a fix is released the advisory will be published.

## Scope

Of particular interest:

- Ways to read or modify a household's data without being a member (Firestore rules).
- Ways to enumerate households or join codes.
- Secrets accidentally committed to the repository.

See [docs/architecture/security.md](docs/architecture/security.md) for the security model.
