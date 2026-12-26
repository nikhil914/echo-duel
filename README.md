# Echo Duel

Offline card battler for Android, built with Godot 4.6.3.

Each round both sides secretly pick one card from a hand of four. Every card you
played in the last three rounds sits on your echo track and fires again at its
weaker or stronger echo power, alongside the new card at its play power. Phases
resolve in order: hush, guard, break, charge, attacks, mend. Planning what will
still be echoing two rounds from now is the whole game.

After the first win against each rival you pick 1 of 3 cards to keep, and you build a
deck of 10 to 12 cards from everything you own (`rules/deck_rules.gd`). Duels pay Shards that
level your cards up to 3, and rivals level theirs as the ladder climbs (`rules/card_levels.gd`).
Chapters 5 to 10 add 12 cards, some with their own rules (Crescendo, Overtone,
Muffle, Feedback, Resound). One Echo Power per duel (Amplify, Freeze or Rewind) charges as your echoes fire
(`rules/echo_power.gd`). Challenges hold a daily duel and the Gauntlet, a run of
beaten rivals with health carried over, three until the first clear and five after (`rules/daily_duel.gd`, `rules/gauntlet.gd`).

## Layout

- `rules/` pure game logic (`Duel`, `Side`, card and rival definitions)
- `view/`, `kit/`, `main.gd` UI
- `data/` card and ladder resources, written by `tools/make_data.gd`
- `tools/level_hp.json` per-level rival tuning, written by `tools/tune_levels.gd`
- `tests/unit/` GUT tests

The campaign has 100 levels in 10 chapters. How they are built, twisted and tuned is
in `docs/levels.md`.

## Screenshots

```sh
xvfb-run -a ~/godot/godot --path . --rendering-driver opengl3 --resolution 540x960 \
  -s tools/screenshots.gd -- docs/screenshots/after
```

Renders the title, rivals, rival intro, duel, pause, help, results, settings and
how-to screens. It uses its own save file, so your progress is not touched. The
1.1.0 UI notes are in `docs/ui-redesign.md`.

## Tests

```sh
GODOT=~/godot/godot tools/test.sh
```

Runs the GUT suite and then boots the game headless for 600 frames; any engine
`ERROR` or `WARNING` in the boot fails the run. CI runs the same script on every
push to `main` and on pull requests.

## Building an APK locally

Needs Godot 4.6.3 with its Android export templates (Editor → Manage Export
Templates) and an Android SDK with `platform-tools` and `build-tools`, set in
Editor Settings → Export → Android.

```sh
GODOT=~/godot/godot tools/build_apk.sh            # build/echo-duel-unsigned.apk
GODOT=~/godot/godot tools/build_apk.sh out.apk debug   # debuggable build
```

The preset exports an unsigned release APK without Gradle. Sign it before installing:

```sh
bt=$ANDROID_HOME/build-tools/<version>
$bt/zipalign -f -p 4 build/echo-duel-unsigned.apk build/aligned.apk
$bt/apksigner sign --ks my.keystore --out build/echo-duel.apk build/aligned.apk
```

## Getting the APK from GitHub

Actions → **Release** → **Run workflow** with the tag box left empty, then
download the `echo-duel-apk` artifact from the finished run (kept for 14 days).

## Releasing

1. Bump `config/version` in `project.godot` (and `version/code` in
   `export_presets.cfg`) and add the notes as `docs/releases/v<version>.md`.
2. Actions → **Release** → **Run workflow** on `main`, with the tag set to
   `v<version>`.

The run checks the tag matches `project.godot` and doesn't exist yet, builds and
signs the APK, then creates the tag on `main` and publishes the GitHub release with
the APK attached and the notes file as its text. Pushing a `v*` tag by hand does the same.

The workflow signs a release build with the keystore in the `RELEASE_KEYSTORE_BASE64`,
`RELEASE_KEYSTORE_PASSWORD`, `RELEASE_KEY_ALIAS` and `RELEASE_KEY_PASSWORD` secrets. Without them it exports a
debuggable test build (`echo-duel-<version>-debug.apk`, marked as a pre-release)
signed with a throwaway key, so a build from one run will not install over a build
from another; uninstall first.

To install, copy the APK to the phone and allow **Install unknown apps** for the
app you open it with (Files, a browser, etc.).

## Google Play

The Play Store bundle, listing text, content answers, graphics and the ordered
checklist are in [docs/store/](docs/store/README.md). The bundle comes from the
**Android Play** preset (Gradle, AAB, target SDK 36) via `tools/build_release.sh`
or the Release workflow. Privacy policy: https://nikhil914.github.io/echo-duel/privacy/

## App updates

The Play build offers newer versions on the title screen through Google Play in-app
updates. `kit/app_updater.gd` is the interface, `kit/play_updater.gd` talks to the
Android plugin in `addons/play_update/`, and `tools/build_release.sh` builds that plugin
before the bundle. The GitHub APK has no plugin and never prompts. To run the plugin's
own tests and lint (needs JDK 17 and an Android SDK):

```sh
addons/play_update/android/gradlew -p addons/play_update/android testReleaseUnitTest lintRelease
```

## Licenses

See [third_party/LICENSES.md](third_party/LICENSES.md).
