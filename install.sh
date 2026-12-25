#!/usr/bin/env bash
# Installs what is needed to restore an iPhone/iPad from recovery mode on Arch Linux,
# then builds the latest idevicerestore into ./build (see build-local.sh).
# Records every package it adds so teardown.sh removes exactly those.
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STATE="$DIR/.install-state"
NEW="$DIR/.new-packages"

if [[ -f "$STATE" ]]; then
  echo "Already installed (found .install-state). Run ./teardown.sh first to reinstall." >&2
  exit 1
fi

command -v pacman >/dev/null || { echo "This script needs Arch Linux (pacman)." >&2; exit 1; }
AUR=$(command -v yay || command -v paru || true)
[[ -n "$AUR" ]] || { echo "Need an AUR helper (yay or paru) for libirecovery." >&2; exit 1; }

before="$(mktemp)"
pacman -Qq | sort >"$before"
usbmuxd_was_active=$(systemctl is-active --quiet usbmuxd && echo yes || echo no)

# Record state now, so teardown works even if a later step fails.
record() { pacman -Qq | sort | comm -13 "$before" - >"$NEW"; }
{
  echo "usbmuxd_was_active=$usbmuxd_was_active"
  echo "installed_at=$(date -Iseconds)"
} >"$STATE"
trap 'record; rm -f "$before"' EXIT

# Runtime: usbmuxd talks to the phone. Build: everything idevicerestore's configure needs.
sudo pacman -S --needed --noconfirm \
  usbmuxd libimobiledevice libimobiledevice-glue libplist libtatsu libzip curl openssl zlib \
  base-devel git autoconf automake libtool pkgconf
"$AUR" -S --needed --noconfirm libirecovery

record
sudo systemctl start usbmuxd

"$DIR/build-local.sh"

echo
echo "Installed packages (removed again by ./teardown.sh):"
sed 's/^/  /' "$NEW"
echo
echo "Device:"
sudo irecovery -q 2>/dev/null | grep -E '^(MODE|PRODUCT)' || echo "  none in recovery mode - check cable / re-enter recovery mode"
echo
echo "Next: ./restore.sh   (ERASES the device)"
