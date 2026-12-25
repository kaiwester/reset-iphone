#!/usr/bin/env bash
# Builds idevicerestore from source into ./build, against the system libraries.
# Installs nothing system-wide and needs no sudo. teardown.sh deletes ./build.
#
# Why: the packaged release (1.0.0, 2024) is refused by Apple's signing server
# for newer iOS ("TSS status=94 ... isn't eligible"); current git works.
# Pin a commit with IDEVICERESTORE_REF=<sha|tag> if HEAD ever breaks.
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$DIR/build/idevicerestore"
REPO="https://github.com/libimobiledevice/idevicerestore.git"
REF="${IDEVICERESTORE_REF:-}"

mkdir -p "$DIR/build"
if [[ ! -d "$SRC/.git" ]]; then
  git clone "$REPO" "$SRC"
fi
git -C "$SRC" fetch --tags origin
if [[ -n "$REF" ]]; then
  git -C "$SRC" checkout --detach "$REF"
else
  git -C "$SRC" checkout --detach origin/HEAD
fi

missing=()
for pc in libirecovery-1.0 libimobiledevice-1.0 libplist-2.0 libtatsu-1.0 libzip libcurl openssl zlib; do
  pkg-config --exists "$pc" || missing+=("$pc")
done
if ((${#missing[@]})); then
  echo "Missing build dependencies: ${missing[*]} - run ./install.sh first." >&2
  exit 1
fi

LOG="$DIR/build/build.log"
cd "$SRC"
if ! { autoreconf -fi && ./configure && make -j"$(nproc)"; } >"$LOG" 2>&1; then
  echo "Build failed. Last lines of build/build.log:" >&2
  tail -20 "$LOG" >&2
  exit 1
fi

echo "Built: build/idevicerestore/src/idevicerestore ($("$SRC/src/idevicerestore" --version))"
