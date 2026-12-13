# Vertical-slice verification

Performed on 2026-12-13 on macOS ARM64. Engine output:

```text
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org
```

## Native red / green evidence

Gameplay and persistence were developed with failing native GDScript assertions
before implementation, using a `SceneTree` runner that exits nonzero on failure.
No .NET test framework or external Godot test plugin was used.

The first test run, against the build-transaction stub, exited **1**:

```text
FAIL: a cottage can be placed on an empty plot
FAIL: building charges exactly 40 coins
FAIL: building occupies chosen plot
FAIL: failed build never charges coins
FAIL: 4 of 10 assertions
```

After implementing only that transaction, it exited **0**:

```text
PASS: 10 assertions
```

Subsequent cycles:

| Behaviour | Observed red | Observed green |
| --- | --- | --- |
| Construction, income, stage thresholds, unlock | 6 / 26 failed | 26 assertions |
| Rechargeable sunshine and capped upgrades | 8 / 41 failed | 41 assertions |
| Shared cottage/garden routine | 2 / 50 failed | 50 assertions |
| Save codec, schema validation, offline catch-up | 2 / 56 failed | 72 assertions |
| Atomic files and backup recovery | 3 / 75 failed | 85 assertions |
| Plot capacity cannot block later lines | 3 / 91 failed | 91 assertions |
| Recovery warning survives gameplay actions | 1 / 24 UI failed | 24 UI assertions |
| Recovery warning cannot expire | 1 / 25 UI failed | 25 UI assertions |

The two-copy cap was added after reproducing the progression dead end where
cottages could otherwise consume every plot. The recovery-warning regression
was reproduced in the actual scene before fixing it.

Final `bash tools/check.sh` exited **0**, including headless editor import,
model/save tests, actual-scene input tests, headless main-scene launch, lint,
format, and Python syntax:

```text
PASS: 91 assertions
UI PASS: 25 assertions
Success: no problems found
7 files would be left unchanged
```

`bash -n` passed for all shell entry points; `git diff --check` passed.
The GitHub Actions workflow is supplied but has not been run remotely.
The staged source tree was also exported into an empty directory (without
`.godot/`, `.tools/`, installed dependencies, or generated assets). A fresh
checksum-verified engine bootstrap, Python virtual environment install, and
`bash tools/check.sh` all passed there with the same 91 model and 25 UI
assertions. This checks the clean-source workflow independently of the working
editor cache; it was not a remote CI run.

## Real rendering and input

The same UI smoke runner was executed with the macOS OpenGL renderer, not only
headlessly. It created a new meadow, clicked real controls, selected plots using
synthetic touch events, built all three lines, advanced the scene's update loop,
upgraded, collected sunshine, toggled reduced motion, and round-tripped a save.

```text
OpenGL API 4.1 Metal - 90.5 - Compatibility - Using Device: Apple - Apple M4
UI PASS: 27 assertions
```

The additional two assertions verify screenshot writes. Both rendered
screenshots were inspected. Headless mode initially exposed the test harness's
unspecified viewport size; the harness now explicitly uses 480 x 854 and local
input coordinates. Actual rendered input had already worked; the corrected
headless runner now exercises the same controls.

## Android export and emulator

**Exported, installed, launched, and played successfully.**

- Official checksum-verified Godot 4.7.2 Android templates.
- JDK 17 and Android build-tools 36.0.0; native export, no Gradle build.
- Debug APK, ARM64, package `org.idleparadise.meadow`, version `0.1.0`.
- Minimum API 24, target/compile API 36.
- Android Emulator 37.3.10, ARM64 Android 15 / API 35, Pixel 6 profile,
  1080 x 2400, headless SwiftShader.
- No requested application permissions in `aapt dump badging`.
- No test, tooling, or screenshot resources inside the APK.
- Original icon and licence notices included; development keystore is ignored.

The actual Android launcher is `com.godot.game.GodotAppLauncher`.
Launching the internal `GodotApp` activity directly is rejected by Android;
the documented command uses the exported launcher.

On-device `adb` touch input built a cottage, completed construction and organic
growth in real time, unlocked and built a garden beside it, displayed the shared
gardening routine, unlocked and built the bakery, upgraded it, and collected
sunshine. Screenshots of the empty meadow, construction, neighbours, and grown
village were captured and inspected. Portrait layout fills the tall screen and
respects the Android safe area.

The app was backgrounded to save, force-stopped, and relaunched. Actual before
and after Android saves were then compared through the native model:

| Save field | Before restart | After restart/catch-up |
| --- | ---: | ---: |
| Saved Unix time | 1797180449 | 1797180551 |
| Simulation elapsed | 290 | 392 |
| Coins | 632 | 2248 |
| Cottage age | 216 | 318 |
| Garden age | 81 | 183 |
| Bakery age | 0 (7s construction remaining) | 95 (completed, stage 3) |

This is **102 seconds and 1,616 coins**, exactly matching deterministic
simulation, including construction and shared rewards. The optional snapshot
check requires at least five actual offline seconds, so identical/stale
snapshots cannot produce a false success:

```sh
bash tools/godot.sh --headless --path . --script tests/run_tests.gd -- \
  --android-snapshots build/android-before-restart.json build/android-after-restart.json
```

```text
PASS: 98 assertions
```

The final Android save also confirmed bakery level 2 and sunshine 0 after the
upgrade/collection touch checks. Logcat showed no GDScript errors or Android
runtime crashes. On APK replacement the emulator logged a cached-shader
recompilation warning; rendering continued successfully.

## Scope and remaining validation

This remains a verified prototype, not a store-ready release. No physical Android
phone, sustained FPS/thermal/battery benchmark, accessibility-service audit,
or distribution signing has been tested. The seven-line Era 1 expansion is
described below. The other five eras, audio, cloud saves, monetisation, and other
platform exports are intentionally not implemented.

To repeat the device checks, install the documented SDK prerequisites and
either connect an ARM64 Android phone with debugging enabled or create an
ARM64 API-35 AVD. Accept SDK licences yourself if prompted. Use the README's
export/install/launcher commands. Do not reuse the debug key for release.
Local SDKs, engine binaries, emulator images, APKs, saves, screenshots, and
logs are git-ignored.

## Follow-up: review fixes and pixel/Caretaker pass

All five merged-PR findings were reproduced with focused native regressions and
fixed in separate local commits: label contrast (2 failures), safe-area conversion
(1), retained foreground remainder (3), keyboard plot navigation (6), and duplicate
offline simulation during backup validation (1). The combined green result was
98 model/save and 42 UI assertions.

The next red/green cycles were:

| Behaviour | Observed red | Final green |
| --- | --- | --- |
| Optional +25% tending, expiry, exact quarter-coins, v1 migration | 3 failures | 120 model/save assertions |
| Walking, gesture boundary, cancellation, one-shot reward | Missing controller | Caretaker runner passes |
| Full-screen pixel world and touch tending | 2 failures plus missing action | 47 UI assertions |
| Per-file CC0 ledger | 3 unlisted art files | 3 licensed art files |
| Integer scaling without Android letterboxing | 1 UI failure | 50 UI assertions |

The first Android capture revealed black margins from the integer stretch setting.
The viewport now expands to device size divided by the integer scale: 1080 x 2400
uses a 540 x 1200 logical viewport, giving four physical pixels per native art pixel.
The replacement APK was exported, installed and captured again; the margins are gone.

`bash tools/check.sh` passed, including all runners, import, launch, lint and format.
A rendered macOS run passed 49 assertions before the additional viewport regression.
Android 15/API-35 ARM64 was exercised again with real taps: construction completed
and a tap on the bakery walked the Caretaker to its door, played the watering
gesture, and persisted `tended: 600`. Logcat contained no script/runtime errors.

Look-review captures are `build/android-pixel-{empty,mid,grown,tending}.png`.
These are actual 1080 x 2400 Android renders. Mid/grown scenes use reproducible
snapshots generated by `tests/android_fixtures.gd` via legal model transactions
and deterministic time advances, not a claim of real-time player progression.
The tending gesture is from a real Android tap. Fixtures are not exported in the APK.
The prior emulator save was retained as `build/android-before-pixel.json`.

To regenerate those test-only snapshots, run:

```sh
bash tools/godot.sh --headless --path . --script tests/android_fixtures.gd
```

## Follow-up: expanded Era 1 and organic village

The playable roster now contains Cottage, Garden & Well, Honey Bakery,
Woodcutter, Forager, Windmill and Tavern, each with three growth stages.
Land purchases extend the six starting plots to nine, twelve and fifteen.
Firewood delivery, flour delivery and tavern gatherings join shared gardening;
their deterministic rewards continue while their participants are offscreen.
Save schema v3 preserves purchased land and migrates v1/v2 without granting
free plots or losing existing tending time.

The meadow uses the actual gap between the HUD panels, including its lower
third on tall displays. Plots are now placed in staggered clusters with varied
spacing and winding footpaths. The internal adjacency grid is unchanged.
Every line has a unique emblem: heart, watering can, pretzel, axe, berries,
wheat or mug. The bakery has an enlarged pretzel board from its first stage.
All art remains original and covered by the per-file CC0 ledger.

### Red / green and regression evidence

| Behaviour | Observed red | Final green |
| --- | --- | --- |
| Seven-line roster and land expansion | 2 failing Era assertions | 49 Era assertions, including migration and shared scenes |
| Era 1 pacing | Idle 41:34, active 33:28; active exceeded 32 minutes | Idle 41:34, active 31:28 |
| Organic placement | 2 failing UI assertions for uniform placement | 436 UI assertions |
| Unique building emblems | All seven required emblems missing | Content runner passes coverage, uniqueness and bitmap checks |

The pacing change adds one extra familiarity tick every third tended world
second instead of every fourth; the income bonus stays at +25%. Completion
means one of each line at stage 3 and level 3, not every land purchase, duplicate
building or all six eras. The active bot uses the real Caretaker controller's
travel/gesture timing on fixed reference positions, without free coins or
instant movement. These are reproducible simulation targets, not a measured
human playtest or a pathfinding benchmark.

Two further regressions were caught and fixed in separate commits:

- Paging a partially filled fifteen-plot meadow selected plot 3 instead of
  returning to plot 0. The final page now wraps explicitly to the first plot.
- Real Android catalogue swipes were unreliable, so a large More button was
  added. A regression then showed that a fixed scroll distance could skip a
  partially visible Forager button. Paging now uses actual button bounds.

Actual-scene tests exercise all seven building buttons and purchased clearings.
At physical sizes 480 x 854, 1080 x 2400 and 1800 x 2400, every purchased plot's
reserved art bounds, including chimney/smoke, stay inside the clearing and
outside the HUD. Plot touch regions do not overlap; keyboard navigation
reaches the plots across pages.

Final `bash tools/check.sh` exited **0**:

```text
PASS: 120 assertions
CARETAKER PASS
ERA PASS: 49 assertions
PACING idle: 41:34; active: 31:28
CONTENT PASS: 3 licensed art files
UI PASS: 436 assertions
Success: no problems found
15 files would be left unchanged
```

This includes headless import and main-scene launch, all native runners, lint,
format and Python syntax checks. The final rendered macOS smoke run also passed:

```text
OpenGL API 4.1 Metal - 90.5 - Compatibility - Using Device: Apple - Apple M4
UI PASS: 438 assertions
```

The two additional rendered assertions verify screenshot writes.

### Android replay, input and visual evidence

The final debug APK was exported, installed and launched on ARM64 Android
15/API 35 at 1080 x 2400. Every Android command explicitly targeted the test
emulator `emulator-5580`, not the user's separate `emulator-5560`.
The shared `.tools/android-sdk` remains in place.

Actual Android save snapshots were replayed through the native model:

| Scenario | Offline time | Exact coin delta | Native runner |
| --- | ---: | ---: | --- |
| Existing v2 save migrated to v3 | 797 seconds | 35,511 | 127 assertions pass |
| Expanded Era 1 save | 13 seconds | 1,846 | 127 assertions pass |

Real taps built and tended a Forager, with the save recording `tended: 598`
and `bonus_quarters: 2`, and purchased land that persisted twelve plots.
After the organic-layout/sign update, a real bakery tap selected the correct
plot and completed travel/tending; a later save still had 441 tended seconds.
The final filtered logcat contained no script errors or Android runtime crashes.

Additional captures under ignored `build/`:

| File | Evidence |
| --- | --- |
| `android-era-village.png` | Complete seven-line village before organic-placement feedback |
| `android-era-tending.png` | Real Forager tending gesture |
| `android-era-more.png` | Real catalogue paging |
| `android-era-new-land.png` | Purchased clearing |
| `android-organic-village.png` | Final staggered clusters, winding paths and seven signs |
| `android-organic-bakery.png` | Real bakery selection and Caretaker walking toward its pretzel sign |

The populated village captures are actual Android renders of reproducible
model-generated fixtures, not a claim of real-time player progression.
`android-organic-bakery.png` shows walking, not the tending gesture itself.
The APK remains at `build/idle-paradise-debug.apk`; generated Android scene
snapshots, screenshots, logs and toolchains are not committed or exported as
game content.
Movement is still direct travel, not collision-aware pathfinding.

### Focused follow-up commits

The implementation and earlier evidence commits, in order, are:

```text
9b141d7 Improve contrast of small meadow labels
a4a3e02 Scale safe-area insets to the current logical viewport
4dfd793 Preserve foreground time remainder across application pauses
762dac3 Make every meadow plot keyboard accessible
61eb9ee Validate backup saves without replaying offline time
f5dee58 Add deterministic tending bonuses and migrate v1 saves
39493e4 Add interruptible Caretaker walking and tending gestures
34fca04 Bring the meadow to life with original pixel art and a tending hero
068808d Fill Android displays without sacrificing integer pixel scaling
2df411f Record Android pixel-pass evidence and reproducible scene fixtures
d99a007 Add the seven-line Era 1 economy and purchasable land
108e13c Open new clearings and keep all plot artwork clear of the HUD
84e359c Add animated firewood, flour, and tavern neighbour routines
f3a438e Give every Era 1 line its own evolving pixel-art silhouette
12b458d Tune tended growth against executable Era 1 pacing targets
6db77f7 Wrap partial clearings back to the first plot
543272e Make every building reachable with a large catalogue paging button
a442810 Keep the campfire clear of plots and add a complete Era 1 scene fixture
94d5cb7 Arrange meadow plots in staggered clusters with winding footpaths
32e7d2d Add a unique sign to every building and a large bakery pretzel
```

This report is recorded in a separate documentation commit. No implementation
commits were squashed or rewritten.
