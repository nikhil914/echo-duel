# Echo Duel

Offline card battler for Android, built with Godot 4.6.3.

Each round both sides secretly pick one card from a hand of four. Every card you
played in the last three rounds sits on your echo track and fires again at its
weaker or stronger echo power, alongside the new card at its play power. Phases
resolve in order: hush, guard, break, charge, attacks, mend. Planning what will
still be echoing two rounds from now is the whole game.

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
```

The preset exports an unsigned release APK without Gradle. Sign it before installing:

```sh
bt=$ANDROID_HOME/build-tools/<version>
$bt/zipalign -f -p 4 build/echo-duel-unsigned.apk build/aligned.apk
$bt/apksigner sign --ks my.keystore --out build/echo-duel.apk build/aligned.apk
```

## Getting the APK from GitHub

Actions → **APK** → **Run workflow**, then download the `echo-duel-apk` artifact
from the finished run (kept for 14 days). Pushing a `v*` tag also attaches the APK
to a GitHub release.

The workflow signs with the keystore in the `APK_KEYSTORE_BASE64`,
`APK_KEYSTORE_PASSWORD` and `APK_KEY_ALIAS` secrets. Without them it uses a
throwaway key, so a build from one run will not install over a build from another;
uninstall first.

To install, copy the APK to the phone and allow **Install unknown apps** for the
app you open it with (Files, a browser, etc.).

## Licenses

See [third_party/LICENSES.md](third_party/LICENSES.md).
