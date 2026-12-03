#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

VERSION="${1:-$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$ROOT/Info.plist")}"
APP="$ROOT/build/StickyNotes.app"
DMG="$ROOT/build/StickyNotes-${VERSION}.dmg"

if [ ! -d "$APP" ]; then
    echo "Сначала соберите приложение: make app" >&2
    exit 1
fi

STAGING="$(mktemp -d "${TMPDIR:-/tmp}/stickynotes-dmg.XXXXXX")"
MOUNT=""

cleanup() {
    if [ -n "$MOUNT" ]; then
        hdiutil detach "$MOUNT" >/dev/null 2>&1 || true
        rmdir "$MOUNT" 2>/dev/null || true
    fi
    rm -rf "$STAGING"
}
trap cleanup EXIT

cp -R "$APP" "$STAGING/"
ln -s /Applications "$STAGING/Applications"

rm -f "$DMG"
hdiutil create \
    -volname "Стикеры" \
    -srcfolder "$STAGING" \
    -ov \
    -format UDZO \
    "$DMG" >/dev/null

# Проверяем, что том монтируется, приложение на месте и подпись валидна.
MOUNT="$(mktemp -d "${TMPDIR:-/tmp}/stickynotes-mount.XXXXXX")"
hdiutil attach "$DMG" -nobrowse -readonly -mountpoint "$MOUNT" >/dev/null

test -d "$MOUNT/StickyNotes.app"
test -L "$MOUNT/Applications"
codesign --verify --deep --strict "$MOUNT/StickyNotes.app"

hdiutil detach "$MOUNT" >/dev/null
rmdir "$MOUNT"
MOUNT=""

echo "DMG: $DMG"
echo "SHA-256: $(shasum -a 256 "$DMG" | awk '{print $1}')"
