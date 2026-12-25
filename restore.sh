#!/usr/bin/env bash
# Erase-restores the connected device with the locally built idevicerestore.
# Uses an .ipsw in this folder if there is one, otherwise downloads the latest
# signed iOS (into this folder). Extra arguments are passed to idevicerestore.
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN="$DIR/build/idevicerestore/src/idevicerestore"

[[ -x "$BIN" ]] || { echo "No local build. Run ./install.sh first." >&2; exit 1; }

if ! sudo irecovery -q 2>/dev/null | grep -q '^MODE: Recovery'; then
  cat >&2 <<'EOF'
No device in recovery mode. With the cable plugged in:
  1. press and release Volume Up
  2. press and release Volume Down
  3. hold the Side button until the cable/computer screen appears
(iPhone 8 and newer; older models differ.)
EOF
  exit 1
fi

cd "$DIR"
shopt -s nullglob
ipsw=(*.ipsw)
if ((${#ipsw[@]})); then
  echo "Using ${ipsw[0]}"
  exec sudo "$BIN" --erase "$@" "${ipsw[0]}"
else
  echo "No .ipsw here; downloading the latest signed iOS (~7-12 GB)."
  exec sudo "$BIN" --erase --latest "$@"
fi
