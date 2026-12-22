# Invitations

Anyone in a household can invite someone else with the household's join code. Typing the code
always works; a link and a QR code make it quicker.

## Invitation link

```
https://brisk-7a0e7.web.app/join/<CODE>
```

**Share invitation** on the household screen opens the system share sheet (WhatsApp, messages,
email…) with a short message holding the link and the code.

```mermaid
flowchart TD
  L[Someone opens the link] --> I{Brisk installed?}
  I -- yes --> A[Android opens Brisk at /join/CODE]
  I -- no --> W[Web page: the code, a download button and steps]
  A --> H{Phone already in a household?}
  H -- no --> J[Join form with the code filled in]
  H -- yes --> S[Household screen: leave first to switch]
  W -. after installing .-> L
```

- **Android App Links.** The manifest declares an `autoVerify` intent filter for
  `https://brisk-7a0e7.web.app/join/…`. Android checks
  `https://brisk-7a0e7.web.app/.well-known/assetlinks.json`, which lists the package and the SHA-256 of
  the **release** signing certificate. So only APKs signed with the release key open links directly;
  debug builds show the browser page. To test a debug build, approve the domain by hand:
  `adb shell pm set-app-links --package com.jbenjamin01.brisk 2 brisk-7a0e7.web.app`.
- **Routing.** go_router receives the path. The redirect sends `/join/:code` to
  `/welcome?code=…` (onboarding in join mode, with the code filled in) or, for a phone that is
  already in a household, to the household screen.
- **Web page.** Static files in `hosting/public`, served by Firebase Hosting (free on the Spark plan).
  `/join/**` rewrites to `join.html`, which reads the code from the path, checks it against the join
  code alphabet and shows it in Spanish or English depending on the browser. It loads no scripts from
  other sites and collects nothing.
- **What a link grants.** The same as the code: joining still goes through the Firestore rules, and
  rotating the code invalidates old links.

## QR code

**QR code** on the household screen shows the same link as a QR code, dark on white whatever the
theme. A phone camera opens the link (so it works with or without Brisk installed). In Brisk, the
scan button in the join code field opens the camera (`mobile_scanner`, QR only) and fills in the
code as soon as it sees an invitation; it also accepts a QR holding only the code. The ML Kit model
comes from Google Play services (`useUnbundled` in `android/gradle.properties`), which keeps it out
of the APK. Without camera permission, the scanner says so and the code can still be typed.

Deploy the page with `firebase deploy --only hosting`. If the release key ever changes, update the
fingerprint in `assetlinks.json` (see [Releasing](../releasing.md)).
