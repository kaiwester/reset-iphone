#!/usr/bin/env bash
# Undoes install.sh: removes only the packages it added, restores usbmuxd's
# previous state, deletes ./build, and offers to delete downloaded firmware.
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STATE="$DIR/.install-state"
NEW="$DIR/.new-packages"

if [[ -f "$STATE" ]]; then
  # shellcheck disable=SC1090
  source "$STATE"

  if [[ "${usbmuxd_was_active:-no}" == "no" ]]; then
    sudo systemctl stop usbmuxd 2>/dev/null || true
  fi

  pkgs=()
  if [[ -s "$NEW" ]]; then
    # only those still installed
    mapfile -t pkgs < <(xargs -r pacman -Qq <"$NEW" 2>/dev/null || true)
  fi
  if ((${#pkgs[@]})); then
    echo "Removing: ${pkgs[*]}"
    sudo pacman -Rns --noconfirm "${pkgs[@]}"
  else
    echo "No packages to remove."
  fi
else
  echo "No .install-state - skipping package removal."
fi

if [[ -d "$DIR/build" ]]; then
  rm -rf -- "$DIR/build"
  echo "Deleted ./build."
fi

shopt -s nullglob
fw=("$DIR"/*.ipsw "$DIR"/*.ipsw.lock "$DIR"/*_Restore "$DIR"/*.shsh* "$DIR"/shsh* "$DIR"/restore_*.log)
if ((${#fw[@]})); then
  echo
  echo "Firmware/logs in this folder: $(du -shc "${fw[@]}" 2>/dev/null | tail -1 | cut -f1)"
  read -rp "Delete them? [y/N] " a
  if [[ "$a" =~ ^[Yy]$ ]]; then
    sudo rm -rf -- "${fw[@]}"   # idevicerestore runs as root, so these are root-owned
    echo "Deleted."
  fi
fi

rm -f "$STATE" "$NEW"
echo "Teardown done."
