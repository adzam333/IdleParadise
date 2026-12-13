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

This is a verified prototype, not a store-ready release. No physical Android
phone, sustained FPS/thermal/battery benchmark, accessibility-service audit,
or distribution signing has been tested. The other five eras, additional
building lines, audio, cloud saves, monetisation, and other platform exports
are intentionally not implemented.

To repeat the device checks, install the documented SDK prerequisites and
either connect an ARM64 Android phone with debugging enabled or create an
ARM64 API-35 AVD. Accept SDK licences yourself if prompted. Use the README's
export/install/launcher commands. Do not reuse the debug key for release.
Local SDKs, engine binaries, emulator images, APKs, saves, screenshots, and
logs are git-ignored.
