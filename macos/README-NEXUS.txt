Mod Loader for MacOS 1.0.13 for macOS (manual install)
=====================================================

This is the Nexus package. It contains no installer scripts or .app bundles.
The GitHub release has the one-click installer if you prefer it:
https://github.com/3amlatte/Mod-Loader-for-MacOS/releases


REQUIREMENTS
------------
- macOS 14 or newer, Apple Silicon or Intel.
- Melvor Idle 2 from Steam, the native macOS C# build.


INSTALL (MANUAL)
----------------
Contents/MacOS and Contents/Resources are inside Melvor Idle 2.app. Finder shows
the .app as one file, so they are hidden until you choose "Show Package
Contents". They are not loose folders in Downloads or next to the .app.

1. Quit Melvor Idle 2.
2. Unzip this package.
3. Find the game app:
   - In Steam, right-click Melvor Idle 2 -> Manage -> Browse local files.
   - Right-click the game app -> Show Package Contents. The app is named
     "Melvor Idle 2.app" in most builds and "Melvor2.app" in some Steam builds;
     it is the same bundle either way.
   Finder now shows a Contents folder.
4. In Contents/Resources, find the game's own data folder:
       data_GamesByMalcs.Melvor2_macos_arm64     (Apple Silicon)
       data_GamesByMalcs.Melvor2_macos_x86_64    (Intel)
   Copy the loader folder with the same name from the top level of this package
   into Contents/Resources:
       data_MelvorModLoader_macos_arm64          (Apple Silicon)
       data_MelvorModLoader_macos_x86_64         (Intel)
   It must sit directly in Contents/Resources, next to the game data folder.
   On an M1/M2/M3/M4 Mac this is normally arm64. If both game data folders exist,
   copy both loaders. If you copy the loader somewhere else (for example into a
   folder of its own), the game shows ".NET assemblies not found" at startup.
5. Copy override.cfg from this package into Contents/MacOS.
   Contents/MacOS is the folder next to Contents/Resources, inside the same
   .app. Put override.cfg directly in it, next to the game executable.
6. Put the mods in place. The mods folder is in your home Library, not the
   Mac's /Library. In Terminal:
       mkdir -p "$HOME/Library/Application Support/MelvorModLoader/mods"
       open "$HOME/Library/Application Support/MelvorModLoader/mods"
   A Finder window opens. Drag ModViewer and BackupSaver from this package's
   mods folder into it and keep their names. Mod Viewer is required.
7. Re-sign the game bundle:
       codesign --force --deep --sign - "/path/to/the game.app"

   Example Steam path (the *.app glob matches Melvor Idle 2.app or Melvor2.app):
       codesign --force --deep --sign - "$HOME/Library/Application Support/Steam/steamapps/common/Melvor Idle 2/"*.app

   macOS keeps a signature for the whole .app. Copying files in changes it, so
   the old signature no longer matches. --force replaces it, --deep signs the
   nested .NET runtime too, and --sign - makes an ad-hoc signature (no Apple
   account needed). It also drops the hardened runtime, which lets the bundled
   .NET runtime load. Run it again after any change inside the app.

   If Terminal says "Operation not permitted", macOS is blocking Terminal from
   changing the app. Open System Settings -> Privacy & Security -> App Management,
   turn Terminal on, quit Terminal, open it again, and run the command again.
   If codesign keeps failing on override.cfg, run the same command without
   --deep:
       codesign --force --sign - "/path/to/the game.app"

8. Start Melvor Idle 2 from Steam.

After step 5, the inside of the app looks like this (the app folder is
"Melvor Idle 2.app", or "Melvor2.app" in some Steam builds):

    Melvor Idle 2.app/
      Contents/
        MacOS/
          Melvor Idle 2                              <- game executable
          override.cfg                               <- step 5
        Resources/
          data_GamesByMalcs.Melvor2_macos_arm64/     <- game data
          data_MelvorModLoader_macos_arm64/          <- step 4

A ".NET assemblies not found" dialog at startup means Godot cannot find the
loader folder at Contents/Resources/data_MelvorModLoader_<suffix>. Check that it
is not one folder too deep and contains MelvorModLoader.dll and libhostfxr.dylib.

If the game's data folder uses a different suffix (for example
data_GamesByMalcs.Melvor2_macos_universal), rename the loader folder to match it
exactly: data_MelvorModLoader_macos_universal. The two suffixes must be the same.

The Mods button, F1, or F2 opens Mod Viewer. Mod Viewer is required and cannot
be disabled. Backup Saver keeps the five newest save backups in:

    ~/Library/Application Support/MelvorModLoader/backups/


RESTORE A BACKUP
----------------
1. Quit Melvor Idle 2.
2. Open the dated backup folder you want.
3. Copy its saves folder over the game's saves folder, keeping the same paths.

The game's user-data folder is usually:

    ~/Library/Application Support/Games By Malcs/Melvor Idle 2/

For Steam it is:

    .../Games By Malcs/Melvor Idle 2/steam/<steam-id>/saves/


UNINSTALL
---------
Quit the game, then delete from the app bundle:
    Contents/MacOS/override.cfg
    every folder named data_MelvorModLoader_* under Contents

Then re-sign:
    codesign --force --deep --sign - "/path/to/the game.app"

Mods and settings stay in ~/Library/Application Support/MelvorModLoader.


COMMON PROBLEMS
---------------
".NET assemblies not found" dialog:
    The loader folder from step 4 is missing or not directly in Contents/Resources.
    Check for Contents/Resources/data_MelvorModLoader_macos_arm64 and open it: it
    must contain MelvorModLoader.dll and libhostfxr.dylib. override.cfg on its own
    is not enough.

"Operation not permitted" from xattr or codesign:
    macOS is not allowing Terminal to change the app. Open System Settings ->
    Privacy & Security -> App Management, turn Terminal on, quit Terminal, open it
    again, and repeat step 7.

"code object is not signed at all" or a codesign failure naming override.cfg:
    Run step 7 without --deep, then start the game:
        codesign --force --sign - "/path/to/the game.app"

Game starts but there is no Mods button:
    Mod Viewer is missing from the mods folder. Repeat step 6 and make sure the
    folder is named ModViewer and contains ModViewer.dll.


NOTES
-----
- No game file is modified or replaced.
- Steam updates replace the app; install the loader again afterwards.
- Safe mode: create an empty file named safe-mode in
  ~/Library/Application Support/MelvorModLoader to start with mods, Mod Viewer,
  and the status line off. Delete it to turn them back on.
- Having issues? Reply in the mod page's Comments/Posts tab and include your Mac
  model, macOS version (and whether it is a VM), the loader version, and:
      ~/Library/Application Support/MelvorModLoader/ModLoaderForMacOS.log
  The log records each startup stage; its last stage line shows how far it got.
  If the game does not start, also try deleting Contents/MacOS/override.cfg. That
  removes the loader completely; if the game still fails, the loader is not the
  cause. Reinstalling restores the file.
- This build is experimental and has not been tested on a physical Mac.
- Windows is not supported. For Windows, use Melvor Mod Loader by falorfrozen:
  https://github.com/falorfrozen-cmd/MelvorModLoader
