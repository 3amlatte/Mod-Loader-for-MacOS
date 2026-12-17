# macOS packaging notes

This folder holds the experimental macOS port: the packaging script, the install script, and
the notes behind the layout.

## Why the layout is what it is

Godot's .NET exporter on macOS puts the C# publish output in

```
Melvor Idle 2.app/Contents/Resources/data_<assembly_name>_macos_<arch>/
```

(`modules/mono/editor/GodotTools/.../ExportPlugin.cs` on the Godot side), and `override.cfg`
must sit next to the executable inside `Contents/MacOS/` (Godot's `override.cfg` lookup is the
executable's directory, and on macOS that is the bundle's `Contents/MacOS`).

When `override.cfg` replaces `dotnet/project/assembly_name` with `MelvorModLoader`, Godot looks
for `Contents/Resources/data_MelvorModLoader_macos_<arch>`. The install script now uses the
suffix of the game's own `data_GamesByMalcs.Melvor2_*` folder, so a renamed or universal folder
still gets a loader next to it. The loader's own `LocateGameData` then finds that folder (or
searches deeper in the app if an update moved it), and the logger/mod folder live in
`~/Library/Application Support/MelvorModLoader` so runtime files do not modify the signed bundle.

Arch names come from the export features: `arm64` and `x86_64`. A universal export writes one
data folder per architecture; the install script reads the native runtime with `lipo` when
possible and falls back to the game executable's architecture for unknown names.

`-ModViewerZip` is optional: without it the packaging script looks for the newest
`ModViewer-*.zip` in `../melvor-idle-2-mods/dist` and bundles that. Only one
Mod Viewer is bundled and required. The install script always installs or updates
`mods/ModViewer`; it warns if another ModViewer exists under a different folder.

Both runtime identifiers are packaged:

| Folder | Runtime identifier | Godot folder suffix |
| --- | --- | --- |
| `arm64/` | `osx-arm64` | `macos_arm64` |
| `x64/` | `osx-x64` | `macos_x86_64` |

## Package layout

```
ModLoaderForMacOS-<version>-macos/
  arm64/data_MelvorModLoader_macos_arm64/     payload, copied into Contents/Resources
  x64/data_MelvorModLoader_macos_x86_64/
  mods/ModViewer/                             bundled Mod Viewer 0.1.49
  mods/BackupSaver/                           preinstalled save backup mod 0.1.0
  Install Mod Loader for MacOS.command        double-click wrapper for install.sh
  Uninstall Mod Loader for MacOS.command      double-click wrapper for uninstall.sh
  install.sh                                  copies and re-signs
  uninstall.sh                                removes the loader and re-signs
  README-MACOS.txt
  override.cfg
  LICENSE.txt
```

The Nexus (`-manual`) package is the same, except that the two loader folders sit at the top
level (`data_MelvorModLoader_macos_arm64/`, `data_MelvorModLoader_macos_x86_64/`) so a manual
copy cannot pick the outer `arm64`/`x64` folder by mistake. It has no scripts.

There is no installer `.app`. Opening an unsigned app is the exact Gatekeeper
prompt this package avoids. The `.command` files and `install.sh` are readable
text scripts.

## Install

Default install: double-click `Install Mod Loader for MacOS.command`.

Terminal fallback:

```bash
bash install.sh ["/path/to/Melvor Idle 2.app"]
```

No `.app` is opened. The script:

1. finds the `.app` (default Steam library, then `/Applications`);
2. finds every `data_GamesByMalcs.Melvor2_*` folder and reads its architecture;
3. copies the matching loader next to each game data folder, using the same suffix;
4. writes `Contents/MacOS/override.cfg` only after at least one loader is installed;
   if it cannot install, it removes a stale `override.cfg` so the game still starts;
5. creates `~/Library/Application Support/MelvorModLoader/mods`;
6. always installs the required bundled `mods/ModViewer` and warns if another
   ModViewer exists under a different folder;
7. installs the preinstalled `mods/BackupSaver` unless the user has explicitly
   disabled it in `mods-disabled`;
8. re-signs the bundle ad-hoc (`codesign --force --deep --sign -`), which is required after
   changing a signed `.app` and also removes the hardened runtime so the bundled Microsoft
   .NET runtime can load. If `--deep` fails on the bundle, it signs the main executable with
   the existing entitlements plus `com.apple.security.cs.disable-library-validation` instead.
   If macOS refuses every write ("Operation not permitted"), the script prints the App
   Management hint from `permission_hint()`.

The `.command` wrapper also tees the output to
`~/Library/Application Support/MelvorModLoader/install.log`, so support can read the run after
the Terminal window closes.

`uninstall.sh` reverses 3–4 and re-signs again.

## What still needs testing on a real Mac

- That the loader data folder is found by the game's Godot build (the path logic comes from
  Godot's source; the game must be the C# export with a `data_*` folder, not `embed_build_outputs`).
- That the ad-hoc `codesign --deep` pass succeeds on the shipped bundle and Gatekeeper is happy
  when Steam launches it.
- That the game assembly from the macOS export has the same managed API as the compile-time reference
  used at compile time (expected: yes, same project and version).
- Steam updates: they replace the bundle, so the install script has to be rerun.

If the game does not start, delete `Contents/MacOS/override.cfg` first;
`ModLoaderForMacOS.log` in Application Support (or the game folder, or `/tmp`) says where it
stopped: its last `stage:` line is the last step that ran.

## Safe mode

Creating an empty file named `safe-mode` in
`~/Library/Application Support/MelvorModLoader` makes `Bootstrap.Run` skip `Loader.Begin()`,
so no mods, Mod Viewer, hotkeys, or status line are started. The game's own managed code still
starts through `StartGodot`, so safe mode separates a mod problem from a game or loader startup
problem. It does not skip `StartGodot`; deleting `override.cfg` does.
