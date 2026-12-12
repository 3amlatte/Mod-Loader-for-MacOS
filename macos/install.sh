#!/bin/bash
# Installs the experimental Mod Loader for MacOS into Melvor Idle 2.app.
#
#   bash install.sh
#   bash install.sh "/Applications/Melvor Idle 2.app"
#   MELVOR_SKIP_SIGN=1 bash install.sh      # do not re-sign the bundle
#
# What it changes inside the .app:
#   Contents/MacOS/override.cfg                         new
#   <folder next to the game data>/data_MelvorModLoader_<same suffix>   new
# Nothing else, and no game file is modified.
#
# Game updates may rename or move the data folder. This script finds the folder by
# its GamesByMalcs.Melvor2.dll instead of assuming one fixed name, and uses the
# architecture of the running Mac or game executable.

set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)

say()  { printf '%s\n' "$*"; }
warn() { printf 'Warning: %s\n' "$*" >&2; }
die()  { printf 'Error: %s\n' "$*" >&2; exit 1; }

# macOS App Management can stop Terminal from changing another app. When that
# happens every write fails with "Operation not permitted", which looks like a
# loader problem. Say what to change instead.
permission_hint() {
    warn "macOS may be blocking this Terminal from changing the app."
    warn "Open System Settings > Privacy & Security > App Management, turn Terminal on,"
    warn "quit Terminal, open it again, and run the installer again."
}

APP=${1:-}
if [ -z "$APP" ]; then
    for candidate in \
        "$HOME/Library/Application Support/Steam/steamapps/common/Melvor Idle 2"/*.app \
        "$HOME/Library/Application Support/Steam/steamapps/common"/*Melvor*.app \
        "/Applications/Melvor Idle 2.app"; do
        if [ -d "$candidate" ]; then APP=$candidate; break; fi
    done
fi

[ -n "$APP" ] || die "Melvor Idle 2.app not found. Pass it: bash install.sh \"/path/to/Melvor Idle 2.app\""
APP=${APP%/}
[ -d "$APP" ] || die "Not a folder: $APP"
[ -f "$APP/Contents/Info.plist" ] || die "Not a macOS .app bundle: $APP"

EXE_NAME=""
if [ -x /usr/libexec/PlistBuddy ]; then
    EXE_NAME=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' \
        "$APP/Contents/Info.plist" 2>/dev/null || true)
fi
[ -n "$EXE_NAME" ] || EXE_NAME=$(basename "$APP" .app)

MACOS="$APP/Contents/MacOS"
RES="$APP/Contents/Resources"
EXE="$MACOS/$EXE_NAME"

[ -d "$MACOS" ] || die "Bundle has no Contents/MacOS folder: $APP"
[ -d "$RES" ]   || die "Bundle has no Contents/Resources folder: $APP"
[ -f "$EXE" ]   || die "Game executable not found: $EXE (is this the game .app?)"

if pgrep -f "$EXE" >/dev/null 2>&1; then
    die "Melvor Idle 2 is running. Quit it, then run this again."
fi

# The loader's own .NET runtime is architecture-specific. Work out which one the
# game will run: a thin executable tells us directly; a universal one uses the Mac.
GAME_ARCH=""
if command -v lipo >/dev/null 2>&1 && [ -f "$EXE" ]; then
    exe_archs=$(lipo -archs "$EXE" 2>/dev/null || true)
    case "$exe_archs" in
        *arm64*x86_64*|*x86_64*arm64*)
            if [ "$(sysctl -n hw.optional.arm64 2>/dev/null || echo 0)" = "1" ]; then
                GAME_ARCH=arm64
            else
                GAME_ARCH=x64
            fi
            ;;
        *arm64*)  GAME_ARCH=arm64 ;;
        *x86_64*) GAME_ARCH=x64 ;;
    esac
fi
if [ -z "$GAME_ARCH" ]; then
    case "$(uname -m)" in
        arm64|aarch64) GAME_ARCH=arm64 ;;
        *)             GAME_ARCH=x64   ;;
    esac
fi

# Reads the architecture of the game's bundled .NET runtime. A universal runtime
# works with either loader, so the executable's architecture is used for it.
native_arch() {
    dir=$1
    for file in "$dir/libcoreclr.dylib" "$dir/libhostfxr.dylib"; do
        [ -f "$file" ] || continue
        command -v lipo >/dev/null 2>&1 || continue
        archs=$(lipo -archs "$file" 2>/dev/null || true)
        case "$archs" in
            *arm64*x86_64*|*x86_64*arm64*) printf 'universal' ;;
            *arm64*)                        printf 'arm64' ;;
            *x86_64*)                       printf 'x64' ;;
            *)                              printf '' ;;
        esac
        return
    done
    printf ''
}

# Use the folder suffix when it is one of the names we know; otherwise fall back
# to the game's architecture. This keeps working if the exporter renames folders.
folder_arch() {
    dir=$1
    suffix=$2
    detected=$(native_arch "$dir")
    case "$detected" in
        arm64|x64) printf '%s' "$detected"; return ;;
        universal) printf '%s' "$GAME_ARCH"; return ;;
    esac
    case "$suffix" in
        *arm64*|*aarch64*)       printf 'arm64' ;;
        *x86_64*|*x64*|*intel*)  printf 'x64' ;;
        *)                       printf '%s' "$GAME_ARCH" ;;
    esac
}

loader_source() {
    arch=$1
    for dir in "$HERE/$arch"/data_MelvorModLoader_*; do
        [ -d "$dir" ] && { printf '%s' "$dir"; return; }
    done
    printf ''
}

installed=0

cleanup_on_error() {
    status=$?
    if [ "$status" -ne 0 ] && [ "${installed:-0}" -eq 0 ]; then
        # Never leave a stale override.cfg pointing at a loader that is not there.
        if [ -f "$MACOS/override.cfg" ]; then
            rm -f "$MACOS/override.cfg" 2>/dev/null || true
            warn "Removed Contents/MacOS/override.cfg so the game can start without the loader."
        fi
    fi
    exit "$status"
}
trap cleanup_on_error EXIT

say "Installing Mod Loader for MacOS into:"
say "  $APP"
say "  loader architecture: $GAME_ARCH"
say ""

# Find every managed game data folder, wherever the current export puts it.
# `find` without -maxdepth keeps this working on the BSD find shipped with macOS.
game_data_list=$(find "$APP/Contents" -type d -name 'data_GamesByMalcs.Melvor2_*' 2>/dev/null || true)

old_ifs=$IFS
IFS='
'
for game_data in $game_data_list; do
    IFS=$old_ifs
    [ -d "$game_data" ] || continue
    [ -f "$game_data/GamesByMalcs.Melvor2.dll" ] || continue

    base=$(dirname "$game_data")
    name=$(basename "$game_data")
    suffix=${name#data_GamesByMalcs.Melvor2_}
    [ "$suffix" = "$name" ] && continue

    arch=$(folder_arch "$game_data" "$suffix")
    src=$(loader_source "$arch")
    if [ -z "$src" ]; then
        warn "This package has no $arch loader; skipping $suffix"
        continue
    fi

    dest="$base/data_MelvorModLoader_$suffix"
    stage="$base/.MelvorModLoader_$suffix.new.$$"
    say "  $arch loader -> ${dest#$APP/}"

    rm -rf "$stage"
    if ! cp -R "$src" "$stage"; then
        rm -rf "$stage"
        permission_hint
        die "Could not copy the loader to $dest"
    fi
    rm -rf "$dest"
    mv "$stage" "$dest"
    installed=$((installed + 1))
done
IFS=$old_ifs

if [ "$installed" -eq 0 ]; then
    die "No C# data folder (data_GamesByMalcs.Melvor2_*) with GamesByMalcs.Melvor2.dll found. Is this the Steam C# build of Melvor Idle 2?"
fi

# Remove loader folders left behind by an older layout, so Godot cannot pick a
# stale one after a game update renamed or moved the data folder.
loader_list=$(find "$APP/Contents" -type d -name 'data_MelvorModLoader_*' 2>/dev/null || true)
old_ifs=$IFS
IFS='
'
for dir in $loader_list; do
    IFS=$old_ifs
    [ -d "$dir" ] || continue
    base=$(dirname "$dir")
    suffix=${dir##*/data_MelvorModLoader_}
    if [ ! -d "$base/data_GamesByMalcs.Melvor2_$suffix" ]; then
        rm -rf "$dir"
        say "  removed stale loader -> ${dir#$APP/}"
    fi
done
IFS=$old_ifs

cat > "$MACOS/override.cfg" <<'EOF'
[dotnet]

project/assembly_name="MelvorModLoader"
EOF
say "  override.cfg -> Contents/MacOS/override.cfg"

SUPPORT="$HOME/Library/Application Support/MelvorModLoader"
MODS="$SUPPORT/mods"
mkdir -p "$MODS"
if [ -f "$HERE/README-MACOS.txt" ]; then
    cp "$HERE/README-MACOS.txt" "$SUPPORT/README.txt" 2>/dev/null || true
fi
say "  mods folder  -> $MODS"

# Mod Viewer is part of the loader: always install/update our copy. It is the only
# mod panel UI and cannot be disabled from inside Mod Viewer.
VIEWER_SRC="$HERE/mods/ModViewer"
if [ -d "$VIEWER_SRC" ]; then
    viewer_other=$(find "$MODS" -mindepth 2 -maxdepth 2 -iname 'modviewer.dll' \
        ! -path "$MODS/ModViewer/ModViewer.dll" -print 2>/dev/null | head -n 1)
    if [ -n "$viewer_other" ]; then
        warn "Another Mod Viewer is installed at $viewer_other"
        warn "The bundled Mod Viewer is required; remove the other ModViewer folder to avoid two."
    fi

    rm -rf "$MODS/ModViewer" 2>/dev/null || true
    mkdir -p "$MODS/ModViewer"
    cp -R "$VIEWER_SRC/." "$MODS/ModViewer/"
    say "  Mod Viewer   -> $MODS/ModViewer"
else
    die "The bundled Mod Viewer was not found. This package is incomplete; reinstall it."
fi

# Backup Saver is preinstalled. Respect an explicit disable, otherwise install/update it.
BACKUP_SRC="$HERE/mods/BackupSaver"
if [ -d "$SUPPORT/mods-disabled/BackupSaver" ]; then
    say "  Backup Saver: disabled by user; left alone"
elif [ -d "$BACKUP_SRC" ]; then
    rm -rf "$MODS/BackupSaver" 2>/dev/null || true
    mkdir -p "$MODS/BackupSaver"
    cp -R "$BACKUP_SRC/." "$MODS/BackupSaver/"
    say "  Backup Saver -> $MODS/BackupSaver"
else
    warn "The bundled Backup Saver was not found; installing the loader without it."
fi

# Any change inside a signed .app invalidates Apple's signature. Re-signing the bundle
# ad-hoc recomputes it and drops the hardened runtime, which also lets the bundled
# Microsoft .NET runtime load. The game's own binary and data are not changed.
if [ "${MELVOR_SKIP_SIGN:-0}" = "1" ]; then
    say "  codesign: skipped (MELVOR_SKIP_SIGN=1)"
else
    if command -v codesign >/dev/null 2>&1; then
        xattr -dr com.apple.quarantine "$APP" 2>/dev/null || true
        say "  codesign: re-signing the bundle ad-hoc (may take a minute)..."
        if ! codesign --force --deep --sign - "$APP" >/dev/null 2>&1; then
            # Some bundles do not survive --deep. Signing just the main executable with
            # disable-library-validation still lets the bundled .NET runtime load, and keeps
            # the JIT entitlements the Godot Mono export needs.
            warn "Whole-bundle signing failed; re-signing the main executable instead."
            sign_tmp=$(mktemp -d 2>/dev/null || echo "/tmp/melvormodloader-sign.$$")
            entitlement_file="$sign_tmp/entitlements.plist"
            if codesign -d --entitlements :- "$EXE" > "$entitlement_file" 2>/dev/null && [ -s "$entitlement_file" ]; then
                /usr/libexec/PlistBuddy -c "Add :com.apple.security.cs.disable-library-validation bool true" \
                    "$entitlement_file" 2>/dev/null || \
                    /usr/libexec/PlistBuddy -c "Set :com.apple.security.cs.disable-library-validation true" \
                    "$entitlement_file" 2>/dev/null || true
            else
                cat > "$entitlement_file" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>com.apple.security.cs.allow-jit</key>
    <true/>
    <key>com.apple.security.cs.allow-unsigned-executable-memory</key>
    <true/>
    <key>com.apple.security.cs.disable-library-validation</key>
    <true/>
</dict>
</plist>
EOF
            fi
            if ! codesign --force --options runtime --entitlements "$entitlement_file" --sign - "$EXE" >/dev/null 2>&1; then
                warn "codesign failed. The loader is installed; if the game will not start:"
                permission_hint
                warn "Then run:"
                warn "  codesign --force --deep --sign - \"$APP\""
                warn "If that still fails, run it without --deep:"
                warn "  codesign --force --sign - \"$APP\""
            fi
            rm -rf "$sign_tmp"
        fi
    else
        warn "codesign not found; the bundle signature is now invalid (the game usually still starts)."
    fi
fi

say ""
say "Done. Start Melvor Idle 2 from Steam."
say "  Log:  $SUPPORT/ModLoaderForMacOS.log"
say "  Mods: $MODS"
say ""
say "Install a mod by extracting its zip into:"
say "  $SUPPORT"
say "(the zip contains a mods/ folder, so it lands in $MODS)"
say ""
say "Experimental build: if the game does not start, run uninstall.sh."
