# Manual build workflow

RIFTBOUND's build pipeline is intentionally **manual-only**. It does not run on `push`, pull requests, tags, releases, or a schedule.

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

- Saving code or pushing a commit does **not** start a build. Only the GitHub Actions **Run workflow** button starts this workflow.
- Do not add `push`, `pull_request`, `schedule`, or `workflow_run` triggers to this file unless the project owner explicitly changes the manual-only policy.
- These are debug builds for early testing, not store-ready signed releases.
- The Android preset currently targets ARM64. A 32-bit-only Android device is not supported by this first preset.
- The Android application ID is currently `com.riftbound.infiniteworlds`. Decide the final store identity before publishing; changing it later creates a separate Android app identity.
- A future signed Android release should use a private upload keystore stored as encrypted GitHub Actions secrets. Never commit a keystore or passwords to this repository.
- macOS, iOS, web, and Android App Bundle (AAB) outputs are not included yet. Add them as separate explicit targets after the initial exports are validated.

## Troubleshooting the previous Android SDK setup failure

The first manual run failed before Godot started because `android-actions/setup-android@v3` requested the removed Android SDK package named `tools`. The workflow now uses `android-actions/setup-android@v4` with `packages: platform-tools`, while the required build-tools, Android platform, NDK, CMake, and current command-line tools are installed explicitly in the next step. This is a source-level fix; it still needs a new manual run to confirm the runner completes the SDK installation and export.

## What counts as verified

A workflow file being committed does not mean a build succeeded. A platform is verified only after a manually started workflow run succeeds and the exported file is downloaded and smoke-tested on that platform. Android additionally needs a real-device install and gameplay check. No build has been started automatically by this commit.
