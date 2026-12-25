#!/usr/bin/env bash
# One-shot: install deps, build idevicerestore, wait for the device in recovery
# mode, erase-restore it, then offer to clean up. Safe to re-run: finished steps
# are skipped. Undo everything with ./teardown.sh.
#
# Usage: ./bootstrap.sh [extra idevicerestore args]
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STATE="$DIR/.install-state"
NEW="$DIR/.new-packages"
SRC="$DIR/build/idevicerestore"
BIN="$SRC/src/idevicerestore"
REPO="https://github.com/libimobiledevice/idevicerestore.git"
REF="${IDEVICERESTORE_REF:-}"   # pin a commit/tag if upstream HEAD ever breaks

before=""
# Append packages installed by this run to the teardown list.
record() {
  [[ -n "$before" && -f "$before" ]] || return 0
  pacman -Qq | sort | comm -13 "$before" - >>"$NEW"
  sort -u -o "$NEW" "$NEW"
  rm -f "$before"
}
trap record EXIT

step() { printf '\n\033[1m==> %s\033[0m\n' "$*"; }
die()  { printf '\033[31mError:\033[0m %s\n' "$*" >&2; exit 1; }

# --- 0. checks --------------------------------------------------------------
command -v pacman >/dev/null || die "This needs Arch Linux (pacman)."
AUR=$(command -v yay || command -v paru || true)
[[ -n "$AUR" ]] || die "Need an AUR helper (yay or paru) for libirecovery."

cat <<'EOF'
This will ERASE the connected iPhone/iPad and install the latest iOS.
After the restore it still asks for the Apple ID it was signed in with
(Activation Lock) - this tool cannot bypass that.
EOF

# --- 1. install packages (recorded for teardown) ----------------------------
if [[ ! -f "$STATE" ]]; then
  step "Installing packages"
  before="$(mktemp)"
  pacman -Qq | sort >"$before"
  {
    echo "usbmuxd_was_active=$(systemctl is-active --quiet usbmuxd && echo yes || echo no)"
    echo "installed_at=$(date -Iseconds)"
  } >"$STATE"

  sudo pacman -S --needed --noconfirm \
    usbmuxd libimobiledevice libimobiledevice-glue libplist libtatsu libzip curl openssl zlib \
    base-devel git autoconf automake libtool pkgconf
  "$AUR" -S --needed --noconfirm libirecovery
else
  step "Packages already installed (skipping)"
fi
sudo systemctl start usbmuxd

# --- 2. build idevicerestore from git into ./build --------------------------
# The packaged 1.0.0 release is refused by Apple's TSS server for current iOS
# (status=94 "isn't eligible"); git HEAD works with the stock Arch libraries.
if [[ ! -x "$BIN" ]]; then
  step "Building idevicerestore"
  mkdir -p "$DIR/build"
  [[ -d "$SRC/.git" ]] || git clone -q "$REPO" "$SRC"
  git -C "$SRC" fetch -q --tags origin
  git -C "$SRC" checkout -q --detach "${REF:-origin/HEAD}"
  LOG="$DIR/build/build.log"
  if ! (cd "$SRC" && autoreconf -fi && ./configure && make -j"$(nproc)") >"$LOG" 2>&1; then
    tail -20 "$LOG" >&2
    die "Build failed - full log: build/build.log"
  fi
fi
echo "Using $("$BIN" --version)"

# --- 3. wait for the device in recovery/DFU mode ----------------------------
in_recovery() {
  local d
  for d in /sys/bus/usb/devices/*; do
    [[ -f $d/idVendor && $(<"$d/idVendor") == 05ac ]] || continue
    case $(<"$d/idProduct") in 1281|1227) return 0 ;; esac   # recovery | DFU
  done
  return 1
}
if ! in_recovery; then
  step "Put the device in recovery mode"
  cat <<'EOF'
With the cable plugged in (iPhone 8 and newer):
  1. press and release Volume Up
  2. press and release Volume Down
  3. hold the Side button until the cable/computer screen appears
Waiting... (Ctrl+C to abort)
EOF
  until in_recovery; do sleep 2; done
fi
echo "Device found in recovery mode."

# --- 4. restore -------------------------------------------------------------
step "Restoring (type YES when asked)"
cd "$DIR"
shopt -s nullglob
ipsw=(*.ipsw)
if ((${#ipsw[@]})); then
  echo "Using ${ipsw[0]}"
  sudo "$BIN" --erase "$@" "${ipsw[0]}"
else
  echo "Downloading the latest signed iOS (7-12 GB). If the device leaves"
  echo "recovery mode during the download, put it back before it finishes."
  sudo "$BIN" --erase --latest "$@"
fi

# --- 5. done ----------------------------------------------------------------
step "Restore finished"
echo "The device reboots to the Hello screen. Unplug it and set it up."
read -rp "Remove the installed tools and downloaded firmware now? [Y/n] " a
if [[ ! "$a" =~ ^[Nn]$ ]]; then
  record
  exec "$DIR/teardown.sh" --yes
fi
