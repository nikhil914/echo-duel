# Release checklist

## Before the first build

- [x] Package name: `com.redbrickdev.echoduel` (Android Play preset). It cannot change after the first upload.
- [x] Android Play preset: Gradle build, Android App Bundle, target SDK 36, adaptive icons from `icon/`.
- [x] Version name and code both come from `config/version` in `project.godot`.
- [ ] Create the upload key and add the three `APK_*` secrets (see [README.md](README.md)).
- [x] Privacy policy page published: https://nikhil914.github.io/echo-duel/privacy/
- [ ] Build the bundle: Actions > Release > Run workflow on `main` with the tag left empty (`v1.7.0` already exists), then download the `echo-duel-aab` artifact. Or run `tools/build_release.sh` locally.

## What the build declares

- Target SDK 36 (Android 16), the Play requirement for new apps since 31 August 2026.
- Permissions: vibration only. No internet permission.
- Android backup of app data is off.
- No ads, analytics, crash reporting or other SDKs. To add any, list the options first and update the privacy policy and Data safety form before shipping.

## Play Console

- [ ] Create the app: Echo Duel: Card Battle, game, free.
- [ ] Store listing from [listing.md](listing.md), with the graphics in [graphics/](graphics).
- [ ] Privacy policy URL: https://nikhil914.github.io/echo-duel/privacy/
- [ ] Data safety: no data collected, no data shared.
- [ ] Ads: no ads.
- [ ] Target audience: 13 and over.
- [ ] Content rating questionnaire, answers in [app-content.md](app-content.md).
- [ ] App access: no login needed.

## Closed test (personal accounts made after 13 November 2023)

- [ ] Recruit at least 15 testers so 12 stay opted in.
- [ ] Upload the bundle to the closed testing track. Ship the best build on day 1 and leave it alone.
- [ ] Keep at least 12 testers opted in for 14 days in a row. Internal testing does not count.
- [ ] Ask testers to actually play; reviewers check engagement.
- [ ] After 14 days, apply for production access and answer the questions about the test.

## Every later upload

- [ ] Bump `config/version`, add `docs/releases/v<version>.md`, run the Release workflow with the tag.
- [ ] Upload the `.aab` from the release to Play.
