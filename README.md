# Idle Paradise

A small, playable Android-first meadow in **Godot 4.7.2 standard** with typed
GDScript. Start on empty land, build a cottage, and watch a neighbourhood grow.
This is the M0/M1 vertical slice, not the complete six-era game.

## Play

On macOS or Linux x86-64, with `curl`, `unzip`, `shasum`, and Python 3.9+:

```sh
bash tools/bootstrap.sh
bash tools/godot.sh --path .
```

The bootstrap downloads the pinned official engine, checks its SHA-512 release
checksum, and keeps it in git-ignored `.tools/`. It uses portable editor data;
it does not replace a system Godot installation. You can instead set `GODOT_BIN`
to an existing **4.7.2 standard** executable and open `project.godot`.

1. Select a vacant plot and press **Build Cottage**.
2. Construction takes four seconds. The cottage starts earning coins, then
   changes appearance at ages 20 and 70 seconds.
3. A stage-two cottage unlocks **Petal Garden**. A stage-two garden unlocks
   **Honey Bakery**.
4. Put a garden next to a cottage: a neighbour walks over to water the flowers,
   earning three extra coins every ten seconds per adjacent pair.
5. Tap the ground to walk your **Caretaker**. Tap a completed building, or use
   **Walk & tend**, to walk to its door and tend it. The short watering gesture
   grants +25% income for ten minutes; refreshing never stacks. Upgrading is a
   separate action in the bottom card. Three visual stages per line and three
   income levels per building are available. Each line has a two-copy
   limit so early buildings cannot fill every plot and block later progression.
6. Use the large **More** button (or scroll the catalogue) for
   **Woodcutter, Forager, Windmill and Tavern**.
   Use **Land +3** to clear three more plots. Tall phones show three rows, using
   the lower meadow; smaller viewports show fewer. **Next area** and arrow keys
   reach every purchased clearing without shrinking the touch targets.
   Plot positions are deterministic but staggered into small clusters; winding
   paths connect their doors. The internal adjacency grid stays unchanged.

**Motion on/off** reduces decorative animation. Every action button is at least
48 logical pixels high. Touch and mouse are supported. Android is portrait-only;
keyboard users can Tab into the meadow and use arrow keys to select any plot.
The desktop window is a development preview, not a finished desktop product.
There is no monetisation, account, advertising, analytics, or network service.

## Verify a clean checkout

```sh
bash tools/bootstrap.sh
python3 -m venv .tools/venv
.tools/venv/bin/pip install -r tools/requirements.txt
bash tools/check.sh
```

`check.sh` imports the project, runs native GDScript gameplay/save/Caretaker tests,
rejects missing or non-CC0 artwork licences, drives
the actual main scene with mouse/touch input, launches the game headlessly,
and checks GDScript lint/format. It fails on Godot script errors even when the
engine returns exit status zero. No .NET or third-party Godot test plugin is
required. GitHub Actions runs this same command on Linux.

To exercise rendering and save screenshots on a machine with a display:

```sh
mkdir -p build
bash tools/godot.sh --path . --script tests/ui_smoke.gd -- --test-mode --capture
```

The smoke test uses a process-specific save and removes its files on success.
It captures `build/meadow-new.png` and `build/meadow-grown.png`. Test-only time
advances are in the test runner; the exported game has no speed or currency cheat.

## Android debug APK

Use JDK 17 and an Android SDK containing `platform-tools`, `build-tools;36.0.0`,
and `platforms;android-36`. Native debug export does not need a Gradle build,
an NDK install, or C#. SDK installation/licence acceptance remains a user step.

```sh
bash tools/android_templates.sh
export JAVA_HOME=/absolute/path/to/jdk-17
export ANDROID_SDK_ROOT=/absolute/path/to/android-sdk
bash tools/android_export.sh
"$ANDROID_SDK_ROOT/platform-tools/adb" install -r build/idle-paradise-debug.apk
"$ANDROID_SDK_ROOT/platform-tools/adb" shell am start \
  -n org.idleparadise.meadow/com.godot.game.GodotAppLauncher
```

The official template bundle is about 1.3 GB; only Android templates are
extracted, and the archive is removed afterwards. The APK is signed with a
locally generated **development-only** key in `.tools/debug.keystore`. This is
not a release signing setup. Never distribute this key as a production key.
The preset exports ARM64 only, requests no Internet permission, and disables
Android cloud backup. Release signing, store listing, adaptive icon polish,
physical-device profiling, and iOS/desktop export are outside this slice.

`android_export.sh` configures the bootstrapped portable editor's SDK settings
inside `.tools/editor_data/`. If you explicitly use a different `GODOT_BIN`,
also set `GODOT_EDITOR_SETTINGS_PATH` to that editor's `editor_settings-4.7.tres`;
the script then changes that specified file instead.

## Simulation and save contract

The pure `ParadiseState` model has no scene, wall-clock, rendering, or platform
dependencies. All production, growth, construction, and shared rewards run on
integer one-second ticks. Splitting the same elapsed interval into different
chunks produces the same state.

| Line | First cost | Construction | Base coins/s | Stage 2 / 3 age |
| --- | ---: | ---: | ---: | --- |
| Clover Cottage | 40 | 4s | 1 | 20s / 70s |
| Petal Garden | 70 | 6s | 2 | 25s / 80s |
| Honey Bakery | 180 | 8s | 4 | 30s / 90s |
| Woodcutter Hut | 120 | 8s | 3 | 90s / 360s |
| Forager Hut | 320 | 10s | 5 | 180s / 720s |
| Clover Windmill | 900 | 12s | 9 | 300s / 1050s |
| Firefly Tavern | 3800 | 15s | 18 | 480s / 1800s |

The cottage also unlocks Woodcutter Hut, followed by Forager Hut, Windmill and
Tavern at each predecessor's second stage. Land expands from six to fifteen
plots in three-plot purchases costing 400, 2200 and 9000 coins.

Each additional copy costs `base cost * (owned copies + 1)` (maximum two per line). Completed buildings
earn `base income * stage * level`. Upgrades cost `base cost * (current level + 1)`.
Construction earns nothing, including its completion tick. The following tick
starts building age and production. Growth takes effect on its exact threshold
tick. Neighbours use orthogonal adjacency in the logical three-column grid,
not visual proximity or diagonal adjacency. A completed pair can award its
bonus on a construction-completion tick if the world clock is divisible by ten.
Woodcutter/Cottage neighbours share a **firewood delivery** (+5/10s),
Windmill/Bakery a **flour delivery** (+9/10s), and Tavern/Cottage an **evening
gathering** (+12/10s). Each route has a visible carrier; rewards also run off-screen.
Legacy sunshine charges remain in migrated state, but the Caretaker replaces
the collection button. The initial three lines retain their fast introductory
growth. The remaining four stretch the hamlet into the first full session.

Tending a completed building gives **+25% income for ten minutes** and an extra
familiarity tick every third world second (about 33% faster growth).
Refreshing resets its timer, never stacks the multiplier. Quarter-coin
remainders are retained exactly; tending is optional and also expires offline.

The pacing runner buys one of every line, expands land as needed, upgrades them
all to level three and waits for stage three. The active bot uses actual
Caretaker travel and gesture times and refreshes tending; it gets no free coins
or instant movement. Targets are **40-55 minutes idle** and **22-32 minutes active**.
These are deterministic bot bounds, not a claim about human playtest duration.

Save schema **v3** lives in `user://paradise.json`; v1/v2 saves migrate automatically
with their coins/buildings intact. V1 has no active tending; v2 keeps its exact
tending timers and quarter-coins. Migration never grants unpurchased land. Purchases, tending, pause,
exit, and a ten-second autosave persist state. Writes use a temporary file,
flush, and rename; the previous valid save remains as `.bak`. Schema, ranges,
types, plot counts, and building identifiers are checked before loading.
Unknown versions and invalid originals are never silently overwritten.
If a backup can be recovered, play continues **read-only** with a visible warning.
Otherwise a temporary meadow is shown with saving disabled. Back up the files
before manually restoring a known-good `.bak` to recover writable play.

Offline progress uses the same simulation for at most **eight hours**, including
construction, stage changes, sunshine, and neighbour income. Clock rollback gives
zero offline progress and preserves the prior saved-time watermark. Saving the
catch-up prevents repeated rewards on reopening. This is local persistence, not
anti-cheat: changing the device clock forward can still award capped progress.
Android pause/resume also catches up without advancing the foreground loop twice.

## Layout and boundaries

- `scripts/catalog.gd`: data for seven Era 1 lines and land costs.
- `scripts/game_state.gd`: deterministic rules and transactions.
- `scripts/save_store.gd`: schema validation, file I/O, recovery, catch-up.
- `scripts/main.gd`: portrait controls, input, lifecycle, autosave.
- `scripts/meadow.gd`: full-screen 16x16-tile world, input and shared animation.
- `scripts/pixel_art.gd`: original pixel building kit and 48-colour palette.
- `scripts/caretaker.gd`: frame-rate-independent walking and interruptible tending.
- `tests/`: native model tests and real-scene input smoke.
- `tools/`: local engine bootstrap, checks, Android export.

The model and save contract are platform-neutral seams for future targets.
There is no server, networking framework, premature six-era content system,
or third-party asset dependency.

## Artwork and licences

Every meadow, building, flower, villager, and animation is originally drawn in
GDScript for this project, on a native pixel grid with integer scaling.
`art_licenses.json` records per-file provenance; content checks cover all files
under `assets/` (excluding generated `.import` metadata) and both art scripts.
Each line has an original readable emblem: heart, watering can, pretzel, axe,
berries, wheat and a tavern mug. The bakery's extra-large pretzel sign is visible
from its first stage. The content check rejects missing or duplicate emblems.
**The original visual artwork is dedicated to CC0 1.0**
([legal text](https://creativecommons.org/publicdomain/zero/1.0/legalcode)).
The source code is MIT licensed; see `LICENSE`. No downloaded game-art pack,
unlicensed sprite, or non-redistributable asset is committed. Godot and its
embedded fonts/libraries have their own licences; see `NOTICE.txt`.

See [verification evidence](docs/verification.md) for the actual red/green,
rendering, and Android checks performed for this slice.
