# Mod Loader for MacOS 1.0.13

An independent mod loader for **Melvor Idle 2**, packaged for macOS on Apple Silicon and Intel.

> **macOS only.** This loader does not support Windows. For Windows, use
> [Melvor Mod Loader by falorfrozen](https://github.com/falorfrozen-cmd/MelvorModLoader).

It implements the same public mod API as Melvor Mod Loader (`IMod`, `ModContext`,
`GameAccess`, `ModWindow`, `Hotkeys`) so existing mod DLLs load unchanged. The
implementation is new; it is not the original loader.

## Changes in 1.0.13

- Fixed startup on game **0.11.9-alpha** (the 16 December 2026 update), which moved the
  game to Godot 4.8. Godot 4.8 needs `Marshaling.Initialize()` after
  `NativeFuncs.Initialize(...)`; without it the engine's strings are read at the wrong
  offsets and the game aborts right after the splash screen, before any mod loads.
- Startup now follows Godot 4.8's generated entry-point order: native functions,
  marshaling, import resolver, managed callbacks, then game script registration.
- The startup stage log now records `marshaling initialized`.
- Tested against the managed game code from **0.11.9-alpha** using the Windows build of
  that game. The loader starts the updated game and mods load normally. The macOS bundle
  itself is still experimental and has not been run on a physical Mac.
- Bundled Mod Viewer updated to **0.1.49** (was 0.1.15). Backup Saver stays at **0.1.0**.

## Changes in 1.0.12

- Documentation and packaging release. The loader code is unchanged from 1.0.11.
- The install steps in both packages now use the same numbering, with step 5 as
  `override.cfg`.
- Step 4 now says to copy the inner `data_MelvorModLoader_*` folder, not the outer
  `arm64` or `x64` folder, and shows where it must end up in `Contents/Resources`.
  A loader copied to the wrong level is the usual cause of the ".NET assemblies not
  found" dialog at startup.
- The docs note that the app bundle is `Melvor Idle 2.app` in most builds and
  `Melvor2.app` in some Steam builds, and the `codesign` example uses a `*.app`
  glob so it works with either name.
- Added a "Re-signing in detail" section explaining what
  `codesign --force --deep --sign -` does and when to run it again.
- The manual (Nexus) package now puts `data_MelvorModLoader_macos_arm64` and
  `data_MelvorModLoader_macos_x86_64` at the top level, so there is no outer
  `arm64`/`x64` folder to copy by mistake.
- Step 6 gives the two Terminal lines that create and open the mods folder, and
  explains that `~/Library` is the home Library, not the Mac's `/Library`.
- New "Common problems" sections in both READMEs, keyed to the exact messages:
  ".NET assemblies not found", "Operation not permitted", a `codesign` failure
  naming `override.cfg`, and a missing Mods button.
- The installer detects macOS App Management blocking Terminal and prints the
  System Settings path instead of only "Operation not permitted". It also shows
  the no-`--deep` fallback when ad-hoc signing fails.
- The `.command` installer now saves its output to
  `~/Library/Application Support/MelvorModLoader/install.log`.
- Bundled Mod Viewer stays at **0.1.15** and Backup Saver at **0.1.0**.

## Changes in 1.0.11

- Tested against the managed game code from **0.11.8-alpha** (the 2 December 2026 update),
  using the same loader DLL and the Windows build of that game. The loader starts the updated
  game and the bundled Mod Viewer and Backup Saver load normally. The macOS bundle itself is
  still experimental and has not been run on a physical Mac.
- The installer no longer assumes the game data folder is called `macos_arm64` or
  `macos_x86_64`. It finds `data_GamesByMalcs.Melvor2_*` by its DLL, reads the architecture
  when possible, and installs the matching loader next to it. This covers renamed or
  universal folders and folders moved deeper inside the app.
- The installer now replaces a loader only after the new copy is complete, and removes loader
  folders left behind when a game update renames or removes its old data folder.
- If installation cannot find the game data, it removes a stale `override.cfg` so the game
  still starts unmodded instead of failing before the loader runs.
- The loader also searches deeper in the app bundle if an update moves the game data folder.
- Bundled Mod Viewer updated to **0.1.15** (was 0.1.13).

Run the installer again after every game update. Steam replaces the app bundle and the
loader is not part of it; a stale `override.cfg` is the usual reason a game update appears
to break startup.

## Changes in 1.0.10

- Fixed a startup crash on Macs whose game app has both an ARM and an Intel data folder.
  The loader could pick `data_GamesByMalcs.Melvor2_macos_x86_64` while running as ARM (or the
  reverse), fail to load the game's assembly, and leave the game to crash. It now picks the
  folder that matches the running process.
- The log now shows the process architecture next to the game data folder, for example
  `Game data folder: ... (Arm64)`.
- If no matching folder exists, the log names the folder it used instead of failing without
  an explanation.

## Changes in 1.0.9

- Added **safe mode**. Create an empty file named `safe-mode` in
  `~/Library/Application Support/MelvorModLoader` to start the game with mods, Mod Viewer,
  and the status line turned off. Delete the file to turn them back on.
- The log now records each startup stage, so its last line shows how far startup got.
- A failure before the loader starts is now written to the log in Application Support and to
  the temporary folder, instead of only the session log.

## Features

- Loads every DLL under `mods` (flat or one folder deep).
- A broken mod is logged and skipped; the game and other mods keep running.
- Raises `ModContext.Frame` once per rendered frame, paused during offline progress.
- Blue status line at the bottom-left for 15 seconds with the version and mod count,
  fading out at the end.
- **Mods** button or **F1** opens **Mod Viewer** (F2 also works). Mod Viewer is part of the
  loader, cannot be disabled, and is reported as a loader error if it is missing.
- Uses Godot's standard `override.cfg` mechanism. No game file is modified or replaced.
- The macOS package installs inside `Melvor Idle 2.app` and re-signs it ad-hoc; mods,
  settings, and logs stay in `~/Library/Application Support/MelvorModLoader`.
- The macOS package includes **Mod Viewer 0.1.49** and **Backup Saver 0.1.0**.
- Backup Saver keeps the five newest save backups in
  `~/Library/Application Support/MelvorModLoader/backups`.
- Installs with a readable `install.sh` script from Terminal; no unsigned installer `.app`.

## Install (macOS)

There is no installer `.app`. The package uses readable `.command` scripts instead:

1. Quit Melvor Idle 2.
2. Unzip the package.
3. Double-click **Install Mod Loader for MacOS.command**.
4. Start Melvor Idle 2 from Steam.

If macOS blocks the `.command`, right-click it -> **Open**, or run `bash install.sh` in Terminal.
The script finds the game, installs the required Mod Viewer 0.1.49, and re-signs the bundle
ad-hoc. If the game is somewhere else: `bash install.sh "/path/to/Melvor Idle 2.app"`.

## Compatibility

The assembly name and public API names remain `MelvorModLoader` because that is the binary
contract existing mods reference. The product and implementation are Mod Loader for MacOS.

## Package

- `ModLoaderForMacOS-1.0.13-macos.zip` - SHA256
  `BEA713B0C0CA6DE72AE365395D0100F0D1746AC3522F17B3700007274D3FB804`
- `ModLoaderForMacOS-1.0.13-macos-manual.zip` (Nexus, no installer scripts) - SHA256
  `7C67411CA554FAF54B736712DD9F23D8FBFB811D7CAFEE2D5AA542FD00B5CEA4`

The macOS package is experimental and has not been run on a physical Mac. The loader and
all 14 3am mods compile against this API.

## License

MIT. Melvor Idle 2 is made by Games by Malcs; this is an unofficial fan project and contains
none of the game's files. The .NET runtime in the package is Microsoft's, under the MIT license.
