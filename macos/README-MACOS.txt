Mod Loader for MacOS 1.0.12 for macOS (experimental)
=================================================

This is Mod Loader for MacOS, an independent loader for Melvor Idle 2. It keeps the public
mod API names so existing mods load, but it is not the original loader. It has
not been tested on a Mac by the author of this build. Treat it as experimental:
back up saves you care about, and know how to Uninstall (bottom of this file).


Requirements
------------
- macOS 14 or newer (the .NET 10 minimum; if the game runs, yours is new enough),
  Apple Silicon or Intel.
- Melvor Idle 2 from Steam, the native macOS build.
- The C# (Godot .NET) build of the game. The loader looks for
  Contents/Resources/data_GamesByMalcs.Melvor2_macos_* inside the app.


Windows
-------
This package is macOS-only. For Windows, use Melvor Mod Loader by falorfrozen:
https://github.com/falorfrozen-cmd/MelvorModLoader


Install (double-click, recommended)
-----------------------------------
There is no installer .app in this package. Opening an unsigned app is exactly
the Gatekeeper prompt this avoids. The package uses a readable .command script
instead; open it in a text editor first if you want to see what it runs.

1. Quit Melvor Idle 2.
2. Unzip this package (double-click the zip).
3. Double-click:
       Install Mod Loader for MacOS.command
   The script finds the game app (Melvor Idle 2.app, or Melvor2.app in some
   Steam builds), copies the matching loader into Contents/Resources, writes
   Contents/MacOS/override.cfg, installs Mod Viewer and Backup Saver, and
   re-signs the bundle. You do not need to find Contents/MacOS yourself.
4. Start Melvor Idle 2 from Steam. The blue loader status line shows at the
   bottom-left for 15 seconds.

If macOS says it cannot open the .command, right-click it and choose Open.
If that still fails, run the same install from Terminal:

       cd ~/Downloads/ModLoaderForMacOS-*-macos
       bash install.sh

The script finds the game in the usual Steam folder; if it cannot, it stops and
tells you to pass the path:

       bash install.sh "/path/to/Melvor Idle 2.app"

It copies the loader into Contents/Resources, writes Contents/MacOS/override.cfg,
creates the mods folder, always installs the required Mod Viewer 0.1.15, and
re-signs the bundle ad-hoc. The double-click script keeps the Terminal window
open so you can read any error.

The script's log is:
    ~/Library/Application Support/MelvorModLoader/install.log


Manual copy (advanced, no script)
---------------------------------
Use this only if you do not want to run install.sh. It does the same copy, but
you must re-sign the bundle yourself or macOS may refuse to start it. The Nexus
package uses the same steps with the same numbers.

Contents/MacOS and Contents/Resources are inside Melvor Idle 2.app. Finder shows
the .app as one file, so they are hidden until you choose "Show Package
Contents". They are not loose folders in Downloads or next to the .app.

1. Quit Melvor Idle 2.
2. Unzip this package.
3. Find the game app:
   - In Steam, right-click Melvor Idle 2 -> Manage -> Browse local files.
   - Right-click the game app -> Show Package Contents. The app is named
     "Melvor Idle 2.app" in most builds and "Melvor2.app" in some Steam builds;
     it is the same bundle either way, so use whichever one is in the folder.
   Finder now shows a Contents folder.
4. In Contents/Resources, find the game's own data folder:
       data_GamesByMalcs.Melvor2_macos_arm64     (Apple Silicon)
       data_GamesByMalcs.Melvor2_macos_x86_64    (Intel)
   Copy the matching loader folder from this package into Contents/Resources:
       arm64/data_MelvorModLoader_macos_arm64
       x64/data_MelvorModLoader_macos_x86_64
   Copy the inner folder that starts with data_MelvorModLoader_, not the outer
   arm64 or x64 folder. After the copy it must sit directly in Contents/Resources:
       Contents/Resources/data_MelvorModLoader_macos_arm64
   If the folder is missing, or landed inside another folder, the game shows
   ".NET assemblies not found" at startup (see If the game does not start).
   On an M1/M2/M3/M4 Mac this is normally arm64. If both game data folders
   exist, copy both loaders.
5. Copy override.cfg from this package into Contents/MacOS.
   Contents/MacOS is the folder next to Contents/Resources, inside the same
   .app. Put override.cfg directly in it, next to the game executable.
6. Copy this package's mods/ModViewer and mods/BackupSaver folders into:
       ~/Library/Application Support/MelvorModLoader/mods/
   Replace any existing ModViewer folder. Mod Viewer is required.

   Easiest: paste these two lines in Terminal. The first creates the folder (the
   ~ means your home folder, not the Mac's /Library), the second opens it.
       mkdir -p "$HOME/Library/Application Support/MelvorModLoader/mods"
       open "$HOME/Library/Application Support/MelvorModLoader/mods"
   Then drag both folders into the window and keep their names. In Finder you can
   also use Go -> Go to Folder (Shift+Command+G) and paste the path.
7. Re-sign the bundle:
       codesign --force --deep --sign - "/path/to/the game.app"

   Example Steam path (the *.app glob matches Melvor Idle 2.app or Melvor2.app):
       codesign --force --deep --sign - "$HOME/Library/Application Support/Steam/steamapps/common/Melvor Idle 2/"*.app

8. Start the game from Steam.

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

If the game's data folder uses a different suffix (for example
data_GamesByMalcs.Melvor2_macos_universal), rename the loader folder to match it
exactly: data_MelvorModLoader_macos_universal. The two suffixes must be the same.


What the loader adds
--------------------
Inside Melvor Idle 2.app:

    Contents/MacOS/override.cfg                            new
    Contents/Resources/data_MelvorModLoader_macos_arm64    new (Apple Silicon)
    Contents/Resources/data_MelvorModLoader_macos_x86_64   new (Intel)

And in the mods folder:

    ~/Library/Application Support/MelvorModLoader/mods/ModViewer    new (0.1.15,
                                                                    required)

No game file is modified or replaced. A copy of the .NET 10 runtime goes into
each loader folder. The game's own binary and data are untouched.

Re-signing in detail
--------------------
macOS keeps a code signature for the whole .app. Adding override.cfg or a loader
folder changes the app's contents, so the old signature no longer matches. macOS
can then refuse to start the app, or the bundled .NET runtime can refuse to load
its libraries.

    codesign --force --deep --sign - "/path/to/the game.app"

- --force replaces the existing signature instead of adding to it.
- --deep also signs the nested code: frameworks and the bundled .NET runtime.
- --sign - creates an ad-hoc signature. No Apple developer account or
  certificate is needed. It does not prove who made the app; it only makes the
  signature valid again for the changed bundle.
- The shipped signature asks for the hardened runtime. Re-signing ad-hoc drops
  that requirement, which is what lets the loader's .NET runtime load.

Run it again after every change inside the app, including after re-running the
installer or after a Steam update. install.sh does this for you; set
MELVOR_SKIP_SIGN=1 to skip it. Re-signing does not touch saves or mods.

If Terminal says "Operation not permitted", macOS is blocking Terminal from
changing the app. Open System Settings -> Privacy & Security -> App Management,
turn Terminal on, quit Terminal, open it again, and run the command again. The
same applies to Full Disk Access on some Macs.

If codesign still fails and names override.cfg (for example "code object is not
signed at all"), run the same command without --deep:
    codesign --force --sign - "/path/to/the game.app"

On a Mac with no developer tools, codesign is part of the Command Line Tools;
macOS offers to install them the first time it is run.


Mods
----
The mods folder lives outside the app, so game updates do not delete mods or
their settings:

    ~/Library/Application Support/MelvorModLoader/mods

Mod zips contain a top-level "mods" folder. Extract them into

    ~/Library/Application Support/MelvorModLoader

and the mod lands in .../MelvorModLoader/mods/<ModName>/.

The loader creates that folder on first start and always uses it on macOS.
MELVOR_MODLOADER_MODS=/some/folder overrides the choice for one launch.

Mod Viewer 0.1.15 is included in this package. The loader's top-bar Mods button
or F1 opens it (F2 also works). Mod Viewer is part of the loader, so its Enable
box is locked and it cannot be disabled. If it is missing, the loader shows an
error and the loader should be reinstalled. install.sh always installs its own
Mod Viewer copy. If another ModViewer exists under a different folder, the
installer warns so you can remove the duplicate.

Mod Viewer 0.1.15 opens the mods folder with the macOS "open" command and
restarts Steam with /bin/sh instead of PowerShell.

Backup Saver 0.1.0 is also preinstalled. It copies your save files after startup
and after each local save, and keeps the five newest dated backups here:

    ~/Library/Application Support/MelvorModLoader/backups/

Each backup keeps the game's folder layout, for example:

    <date_time>/steam/<steam-id>/saves/save_<save-id>.sav

To restore, quit the game and copy a backup's `saves` folder over the game's
`saves` folder, keeping the same paths. Backups are outside the game .app, so
Steam updates do not remove them. If you disable Backup Saver in Mod Viewer,
the installer leaves it disabled.

Most other mods are net10.0 class libraries and are platform-neutral. F1-F9 may
require holding Fn on Apple keyboards; the Mods button in the game's top bar
always works.


Log
---
    ~/Library/Application Support/MelvorModLoader/ModLoaderForMacOS.log

It is rewritten on every start and records each startup stage, so the last stage
line shows how far startup got. A failure before the loader starts is written to
that file and to the temporary folder too. The install script's own log is
install.log in the same folder. If Application Support is not writable, the
loader falls back to the game folder and then /tmp.


Safe mode
---------
Create an empty file named safe-mode in:

    ~/Library/Application Support/MelvorModLoader

The game then starts with mods, Mod Viewer, hotkeys, and the blue status line
turned off. Delete the file to turn them back on. Safe mode still runs the
loader; to test without the loader, delete override.cfg (below).


If the game does not start
--------------------------
A dialog that says ".NET assemblies not found" and names
Contents/Resources/data_MelvorModLoader_... means override.cfg is working but
Godot cannot find the loader folder. The copy is missing, is one folder too deep
(for example Resources/arm64/data_MelvorModLoader_...), or is named after the
other architecture. Check that Contents/Resources/data_MelvorModLoader_<same
suffix as the game data folder>/ exists and contains MelvorModLoader.dll and
libhostfxr.dylib. Re-run the installer, or redo step 4 above.

"Operation not permitted" while running codesign or xattr:
macOS is not allowing Terminal to change the app. Open System Settings ->
Privacy & Security -> App Management, turn Terminal on, quit Terminal, open it
again, and run the command again.

A codesign error that names override.cfg ("code object is not signed at all"):
run the re-sign command without --deep. See Re-signing in detail above.

Game starts but the Mods button is missing:
Mod Viewer is missing from ~/Library/Application Support/MelvorModLoader/mods.
Repeat step 6; the folder must be named ModViewer and contain ModViewer.dll.

0. After a game update, run the installer again first. Steam replaces the .app
   bundle, and an old override.cfg can then point at a loader folder that is no
   longer there. The installer repairs that, and removes a stale override.cfg if
   it cannot install.
1. Delete Contents/MacOS/override.cfg inside the app. That removes the loader
   completely; if the game still fails, the loader is not the cause.
   Reinstalling the loader restores the file.
2. In Steam, open Melvor Idle 2 -> Properties -> Launch Options and try
   --rendering-driver opengl3, then --rendering-driver mobile.
3. If you report it, include your Mac model, macOS version, whether it is a VM,
   the loader log above, and the game's own log, usually:
       ~/Library/Application Support/Games By Malcs/Melvor Idle 2/logs/godot.log


Uninstall
---------
Double-click:
    Uninstall Mod Loader for MacOS.command

If macOS blocks it, right-click -> Open. Or in Terminal, from the unzipped
package:

    bash uninstall.sh

Or pass the game path:

    bash uninstall.sh "/path/to/Melvor Idle 2.app"

Or manually, inside the app bundle, delete:
    Contents/MacOS/override.cfg
    every folder named data_MelvorModLoader_* under Contents

Mods and settings (including the installed ModViewer) stay in Application
Support; delete that folder yourself to remove them.

If the game ever fails to start, deleting Contents/MacOS/override.cfg is enough
to run it unmodded.


Known limits
------------
- Experimental and not tested on a Mac.
- Steam updates replace the .app and remove the loader; install it again.
- The game is in Early Access; a game update can break the loader or a mod until
  they are updated.
- The loader writes nothing into your save files. A cheat mod changes your
  character the same way playing would, and those changes stay if you remove it.
- There is no installer app and nothing is notarized by Apple. You run a readable
  shell script instead of opening an unsigned .app.
