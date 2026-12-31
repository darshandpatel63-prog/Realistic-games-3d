# Manual build workflow

RIFTBOUND's build pipeline is **manual by default**. A single explicitly marked Android build attempt is also gated to a `main` push that changes this workflow file and includes the `[try-android-build]` commit marker. Pull requests, tags, releases, schedules, and ordinary gameplay pushes do not start builds.

## Platforms in the first build workflow

| Selection | Output | Notes |
|---|---|---|
| Android | Debug APK, ARM64 | Installable APK for device testing. Uses the default Android debug signing key. |
| Windows | x86_64 executable ZIP | Windows `.exe` is exported with game data embedded. |
| Linux | x86_64 executable ZIP | Linux executable is marked executable before packaging. |
| All | All three outputs | Three jobs can run in parallel. |

Godot export presets live in the repository root at `export_presets.cfg`. The engine and export templates are pinned to Godot 4.8.0 in the workflow. Android uses Java 17 and an Android SDK configured on the runner. GitHub actions are refreshed to checkout v7, setup-java v6, setup-android v4, and upload-artifact v7. The Android SDK setup action is v4 and installs only `platform-tools`; it does not request Google's removed legacy `tools` package.

## Run it manually from GitHub on Android

1. Open the repository: [Realistic-games-3d](https://github.com/darshandpatel63-prog/Realistic-games-3d).
2. Tap **Actions**.
3. Select **RIFTBOUND Manual Builds** from the workflow list.
4. Tap **Run workflow**.
5. Choose `all`, `android`, `windows`, or `linux`.
6. Keep the branch set to `main`, then tap the green **Run workflow** button.
7. Open the new run after it starts. Wait for the selected job(s) to finish.
8. Open the run's **Artifacts** section and download the requested platform artifact.

The artifact retention is one day to limit storage use. Download the file before it expires. The APK artifact contains `RIFTBOUND.apk`; the desktop artifacts are ZIP files.

## Important build boundaries

- Ordinary gameplay commits do **not** start a build. The one-off Android attempt is the only push-based exception; future manual runs still use the GitHub Actions **Run workflow** button.
- Keep push triggers limited to explicitly marked, one-off build attempts. Do not add pull-request, schedule, or workflow-run triggers.
- These are debug builds for early testing, not store-ready signed releases.
- The Android preset currently targets ARM64. A 32-bit-only Android device is not supported by this first preset.
- The Android application ID is currently `com.riftbound.infiniteworlds`. Decide the final store identity before publishing; changing it later creates a separate Android app identity.
- A future signed Android release should use a private upload keystore stored as encrypted GitHub Actions secrets. Never commit a keystore or passwords to this repository.
- macOS, iOS, web, and Android App Bundle (AAB) outputs are not included yet. Add them as separate explicit targets after the initial exports are validated.

## Troubleshooting the previous Android SDK setup failure

The first manual run failed before Godot started because `android-actions/setup-android@v3` requested the removed Android SDK package named `tools`. The workflow now uses `android-actions/setup-android@v4` with `packages: platform-tools`, while the required build-tools, Android platform, NDK, CMake, and current command-line tools are installed explicitly in the next step. This is a source-level fix; it still needs a new manual run to confirm the runner completes the SDK installation and export.

## What counts as verified

A workflow file being committed does not mean a build succeeded. A platform is verified only after its workflow run succeeds and the exported file is downloaded and smoke-tested. Android additionally needs a real-device install and gameplay check. The current marked update requests one automatic Android debug build; its result must be checked separately.


## One-off Android build attempt from the main update

A single automatic Android debug APK attempt is enabled for the game update commit marked with `[try-android-build]`. It is gated to a push that changes this workflow file on `main`; ordinary gameplay-code pushes do not start another build. Manual workflow dispatch remains available for Android, Windows, and Linux exports. The Android job now runs the automated production/conveyor smoke test and the player route-control smoke test before export. Its APK artifact is retained for seven days.

The one-off attempt is considered successful only when the Android job completes and the `RIFTBOUND.apk` artifact is present. Android additionally needs an install and gameplay check on a real ARM64 device; a successful cloud export alone does not prove device compatibility.


## Godot parser regression checks

The Android workflow independently reloads `player_controller.gd` with Godot's GDScript compiler before gameplay smoke tests. This separates a script-preload/parse regression from failures in the creature and production gameplay checks. The creature-ecology test also uses a distinct node variable for its second chunk, avoiding a same-scope local-name collision.


## Core GDScript compatibility cleanup

The Godot 4.8 runner also checks that core player, water utility, fishing, predator, campfire, and procedural audio scripts compile. Primitive cone visuals use the supported cylinder mesh with a zero-radius top. Mobile touch look queries the viewport visible rectangle, and procedural audio uses the supported `sin()` function.


## Android Gradle export configuration

The Android export preset now enables Godot's Gradle build path because the preset overrides minimum SDK 24 and target SDK 36. The project also enables ETC2/ASTC texture import as required by Godot's Android export validation. The debug APK remains signed with Godot's default debug key and is for device testing, not Google Play release.
