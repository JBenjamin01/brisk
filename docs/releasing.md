# Releasing

Releases are signed APKs attached to [GitHub Releases](https://github.com/JBenjamin01/brisk/releases).
Every release must be signed with the **same key**: Android only installs an update over an existing
app when both carry the same signature.

## Flow

1. Open a `chore/release-x.y.z` pull request that bumps `version` in `pubspec.yaml` (`x.y.z+N`, with
   `N` one higher than the previous build number) and adds the `CHANGELOG.md` entry. Merge it.
2. Tag `main` and publish the release:

   ```bash
   git switch main && git pull
   git tag -a vX.Y.Z -m "vX.Y.Z - Name"
   git push origin vX.Y.Z
   gh release create vX.Y.Z --title "vX.Y.Z - Name" --notes-file <notes.md>
   ```

3. Publishing triggers the [Release workflow](../.github/workflows/release.yml). It checks that the
   tag matches `pubspec.yaml`, builds the APK signed with the release key, and attaches
   `brisk-vX.Y.Z.apk` plus its SHA-256 checksum to the release. The signing certificate is printed in
   the job summary.

If the workflow fails after the release is published, fix the cause and run it again from the
Actions tab (**Run workflow**, with the tag).

## Signing

The release build reads the key from, in order:

| Source | Used by |
|---|---|
| `android/key.properties` | Local release builds |
| `BRISK_KEYSTORE_PATH`, `BRISK_KEYSTORE_PASSWORD`, `BRISK_KEY_ALIAS`, `BRISK_KEY_PASSWORD` | The release workflow |

Without either, release builds fall back to the debug key so `flutter run --release` works for
anyone. The workflow sets `BRISK_REQUIRE_RELEASE_SIGNING=true`, which turns that fallback into a
build error, so a debug-signed APK is never published.

Keystores and `key.properties` are git-ignored and must never be committed.

### Repository secrets

| Secret | Value |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | The `.jks` file, base64-encoded |
| `ANDROID_KEYSTORE_PASSWORD` | Keystore password |
| `ANDROID_KEY_ALIAS` | Key alias (`brisk`) |
| `ANDROID_KEY_PASSWORD` | Key password |

### Creating the key (once)

```powershell
keytool -genkeypair -v -keystore $env:USERPROFILE\brisk-release.jks `
  -alias brisk -keyalg RSA -keysize 2048 -validity 10000
```

Back up the `.jks` file and its passwords somewhere safe outside the repository (for example a
password manager). **If the key is lost, installed apps can no longer be updated**: everyone would
have to uninstall Brisk and install it again.

Then store it as secrets (each command asks for the value):

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$env:USERPROFILE\brisk-release.jks")) | gh secret set ANDROID_KEYSTORE_BASE64
gh secret set ANDROID_KEYSTORE_PASSWORD
gh secret set ANDROID_KEY_ALIAS
gh secret set ANDROID_KEY_PASSWORD
```

### Local signed build (optional)

Create `android/key.properties`:

```properties
storeFile=C:/Users/<you>/brisk-release.jks
storePassword=...
keyAlias=brisk
keyPassword=...
```

Release builds run Android lint, which needs **JDK 21 or newer** (on JDK 17 it crashes with
`NoSuchMethodError: List.removeLast()`). Point Flutter at one with `flutter config --jdk-dir <path>`,
then run `flutter build apk --release`.

## Invitation links

`hosting/public/.well-known/assetlinks.json` lists the SHA-256 of the release certificate (shown in
the release job summary). Android only opens invitation links in Brisk when it matches, so update it
and run `firebase deploy --only hosting` if the key ever changes.
