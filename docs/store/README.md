# Google Play release

One ordered checklist for putting Echo Duel on Google Play. Package `com.redbrickdev.echoduel`, first Play version **1.8.1**, version code **10801**. The package name can never change after the first upload.

| File | Use |
| --- | --- |
| [listing.md](listing.md) | Name, descriptions, category, tags, contact details |
| [app-content.md](app-content.md) | Answers for every App content form, with the reason for each |
| [release-notes.md](release-notes.md) | Release notes for the first Play release |
| [graphics/](graphics) | Icon, feature graphic, six phone screenshots |
| [play-upload.md](play-upload.md) | Automatic upload to internal testing: setup, releases, retries |
| [video-shot-list.md](video-shot-list.md) | Plan for an optional store video |

Privacy policy: https://nikhil914.github.io/echo-duel/privacy/

## Checklist

### Before Play Console

- [x] Upload key created and stored in the repo secrets (see [The upload key](#the-upload-key)).
- [ ] Back up the key file and its password outside GitHub. Secrets cannot be read back.
- [ ] Build the release: Actions > **Release** > **Run workflow** on `main` with the tag `v1.8.1`. Download `echo-duel-1.8.1.aab` from the [releases page](https://github.com/nikhil914/echo-duel/releases). Do not upload 1.8.0, which has the older icon.
- [ ] Play a duel on a phone with `echo-duel-1.8.1.apk` from the same release.

### In Play Console

1. [ ] **Create app.** Name `Echo Duel: Card Battle`, default language English (United States), Game, Free. Accept the declarations.
2. [ ] **App content.** Fill in every form from [app-content.md](app-content.md). The financial features and health forms must be sent even though the answer is "none".
3. [ ] **Store settings.** Category Card, tags and contact details from [listing.md](listing.md).
4. [ ] **Main store listing.** Name, short and full description from [listing.md](listing.md). From [graphics/](graphics): `icon-512.png`, `feature-graphic.png`, then `screenshot-1` to `screenshot-6` in that order.
5. [ ] **Closed test, only if needed.** Personal developer accounts created after 13 November 2023 must run one before production. For any other account, skip to step 7.
   - Testing > Closed testing > create a track, choose countries and add testers. Invite about 15, so that 12 stay.
   - Create a release, accept Play App Signing, upload `echo-duel-1.8.1.aab` and paste [release-notes.md](release-notes.md). Send it for review.
   - Share the opt-in link. At least 12 testers must stay opted in for 14 days in a row. Internal testing does not count.
   - Anyone with the GitHub APK must uninstall it first: Google signs the Play copy with a different key.
6. [ ] **Apply for production.** After the 14 days, Dashboard > Apply for production. Answer the questions about the test. Google says the review usually takes seven days or less.
7. [ ] **Production release.** Production > Create new release, add the tested bundle from the library (or upload it, accepting Play App Signing), paste [release-notes.md](release-notes.md), choose countries and send for review.

### Every later upload

A new release also goes to internal testing on its own once [play-upload.md](play-upload.md) is set up.

- [ ] Raise `config/version` in `project.godot`. The version code comes from it (1.8.1 becomes 10801) and must be higher than any code already uploaded.
- [ ] Set the same version in both presets in `export_presets.cfg`, and raise the **Android** preset's own code by one.
- [ ] Add `docs/releases/v<version>.md`, then run the Release workflow on `main` with the tag `v<version>`.
- [ ] Decide the update priority. `inAppUpdatePriority` (0 to 5) is set per release through the Play Developer API, not in Play Console, cannot be changed after rollout and defaults to 0. At 4 or 5 the game opens Play's full-screen update instead of its own prompt.
- [ ] Check the bundle's signer: `keytool -printcert -jarfile echo-duel-<version>.aab` must show the SHA-256 below.
- [ ] If the game gains network access, ads, analytics or purchases, update [app-content.md](app-content.md), the Play forms and the privacy policy first.

## Play rules checked on 22 December 2026

| Rule | Echo Duel | Source |
| --- | --- | --- |
| New apps target Android 16 (API 36) | Target SDK 36 | [Target API level](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en) |
| Native code supports 16 KB pages | 64-bit libraries are aligned to 16 KB | [16 KB page size](https://android-developers.googleblog.com/2025/05/prepare-play-apps-for-devices-with-16kb-page-size.html) |
| New apps upload an Android App Bundle | Built by the **Android Play** preset, about 52 MB | [App Bundle FAQ](https://developer.android.com/guide/app-bundle/faq?hl=en), [size limits](https://support.google.com/googleplay/android-developer/answer/9859372?hl=en) |
| Launcher icon stays inside the safe area; themed layer is optional | Foreground, background and monochrome layers | [Adaptive icons](https://developer.android.com/develop/ui/views/launch/icon_design_adaptive) |
| Icon 512x512 32-bit PNG, feature graphic 1024x500 without alpha, 2 to 8 screenshots | All in [graphics/](graphics) | [Preview assets](https://support.google.com/googleplay/android-developer/answer/9866151?hl=en) |
| Name up to 30 characters, no ranking or price claims | 22 characters | [Metadata policy](https://support.google.com/googleplay/android-developer/answer/9898842?hl=en) |
| Privacy policy linked in Play Console, and a link or text in the app | Public page, and Settings > Privacy in the game | [User Data policy](https://support.google.com/googleplay/android-developer/answer/10144311) |
| 12 testers for 14 days on newer personal accounts | Step 5 | [Testing requirements](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en) |
| Release notes up to 500 characters | [release-notes.md](release-notes.md) | [Releases](https://support.google.com/googleplay/android-developer/answer/9859348?hl=en) |

## The upload key

One key signs the GitHub APK and is the Play **upload key** for the bundle. The first bundle uploaded sets it, so never upload one signed with another key.

- Owner: `CN=Echo Duel, O=Red Brick Dev, C=AE`
- SHA-256: `A2:B3:1F:05:BA:56:09:A6:DC:65:5C:C3:A3:E7:79:89:09:5D:6D:72:7F:8B:97:F1:ED:A4:C3:52:DD:AF:8C:E1`
- Repo secrets: `RELEASE_KEYSTORE_BASE64`, `RELEASE_KEYSTORE_PASSWORD`, `RELEASE_KEY_ALIAS`, `RELEASE_KEY_PASSWORD`. If the key secret is missing, the workflow makes a debug build instead, so do not run it with a tag.

If the key is lost, the account owner can ask for an upload key reset in Play Console.

## Building the bundle locally

```sh
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=/path/to/upload-key.jks
export GODOT_ANDROID_KEYSTORE_RELEASE_USER=<key alias>
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=<keystore password>
GODOT=~/godot/godot tools/build_release.sh      # tests, then build/echo-duel.aab
```

Godot signs with one password, so the key and the keystore must share it here. `PLAY_BUILD=check tools/build_release.sh` runs the same export with a throwaway key, then deletes the bundle and the key.
