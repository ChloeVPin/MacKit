#!/bin/bash
# Packs a built MacKit.app into a disk image with a shortcut to Applications.
#
#   Tools/make-dmg.sh <path to MacKit.app> <output.dmg>
#
# The image is checked after it's made: it has to pass hdiutil's own
# verification, and the app inside has to keep a valid signature. An app
# signed for debugging, or without the Hardened Runtime, is refused: either
# one lets other programs on the Mac reach into MacKit.
set -euo pipefail

app="${1:?path to MacKit.app}"
dmg="${2:?output .dmg path}"

# Fails unless the app is signed the way a release has to be.
check_signature() {
    local signature entitlements
    codesign --verify --deep --strict "$1"
    signature="$(codesign -dv "$1" 2>&1)"
    if ! grep -Eq '^CodeDirectory .*flags=0x[0-9a-f]+\(([a-z-]+,)*runtime[,)]' <<<"$signature"; then
        echo "$1 is signed without the Hardened Runtime. Build it with the Release configuration." >&2
        return 1
    fi
    entitlements="$(codesign -d --entitlements - --xml "$1" 2>/dev/null)"
    if grep -q 'com\.apple\.security\.get-task-allow' <<<"$entitlements"; then
        echo "$1 carries the debugging entitlement get-task-allow. Build it with the Release configuration." >&2
        return 1
    fi
}

[ -d "$app" ] || { echo "No app at $app" >&2; exit 1; }
check_signature "$app"

stage="$(mktemp -d)"
mount=""
# Runs on any exit, so a failed check never leaves the image attached.
cleanup() {
    [ -z "$mount" ] || hdiutil detach -quiet -force "$mount" 2>/dev/null || true
    [ -z "$mount" ] || rmdir "$mount" 2>/dev/null || true
    rm -rf "$stage"
}
trap cleanup EXIT

# ditto keeps the signature, extended attributes, and symlinks intact.
ditto "$app" "$stage/MacKit.app"
ln -s /Applications "$stage/Applications"

mkdir -p "$(dirname "$dmg")"
rm -f "$dmg"
# ULFO (lzfse) opens faster than the older zlib format and is about as small.
hdiutil create -quiet -volname "MacKit" -srcfolder "$stage" -fs APFS -format ULFO "$dmg"

hdiutil verify -quiet "$dmg"
mount="$(mktemp -d)"
hdiutil attach -quiet -nobrowse -readonly -mountpoint "$mount" "$dmg"
check_signature "$mount/MacKit.app"
version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$mount/MacKit.app/Contents/Info.plist")"
hdiutil detach -quiet "$mount"
rmdir "$mount" 2>/dev/null || true
mount=""

echo "Made $dmg (MacKit $version, $(du -h "$dmg" | cut -f1 | tr -d ' '))"
