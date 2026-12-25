# reset-iphone

Erase-restore an iPhone (e.g. forgotten passcode) from **Arch Linux** — no Mac, no iTunes.
Thin, reversible wrapper around [idevicerestore](https://github.com/libimobiledevice/idevicerestore)
from the libimobiledevice project.

> **This erases everything on the device.** After the restore the device still asks for the
> Apple ID it was signed in with (Activation Lock). This tool does not and cannot bypass that.

## Requirements

- Arch Linux (or derivative, e.g. Omarchy) with `sudo`
- An AUR helper: `yay` or `paru`
- USB cable, ~25 GB free disk space (firmware download + extraction)

## Usage

```bash
./install.sh     # install deps, build idevicerestore into ./build
./restore.sh     # erase-restore the device in recovery mode
./teardown.sh    # remove everything install.sh added
```

**Recovery mode** (iPhone 8 and newer), cable plugged in: press and release Volume Up,
press and release Volume Down, hold the Side button until the cable/computer screen appears.
The device may leave recovery mode while the firmware downloads — re-enter it before the
download finishes.

`restore.sh` uses an `.ipsw` in this folder if present, otherwise downloads the latest
signed iOS (7–12 GB). Extra arguments go to `idevicerestore`.

## What each script does

| Script | Does |
|---|---|
| `install.sh` | Installs `usbmuxd`, build deps and `libirecovery` (AUR); records every newly installed package in `.new-packages`; starts `usbmuxd`; runs `build-local.sh`. |
| `build-local.sh` | Clones and builds idevicerestore into `./build`. Nothing installed system-wide, no sudo. Set `IDEVICERESTORE_REF=<sha>` to pin a commit. |
| `restore.sh` | Checks for a device in recovery mode, then runs `idevicerestore --erase`. |
| `teardown.sh` | Removes only the packages `install.sh` added, restores `usbmuxd`'s previous state, deletes `./build`, offers to delete firmware. |

## Why build from source?

The packaged idevicerestore 1.0.0 (2024) is rejected by Apple's signing server for newer iOS:

```
TSS server returned: STATUS=94&MESSAGE=This device isn't eligible for the requested build.
```

Current git builds against the stock Arch libraries and works. The AUR `idevicerestore-git`
package is avoided on purpose: it replaces six system libraries with `-git` versions and
conflicts with the repo packages.

Tested: iPhone 12 Pro (`iPhone13,3`), iOS 27.3.1, idevicerestore `1e04e19`, December 2026.

## Troubleshooting

- **"none in recovery mode" / "Unable to connect"** — re-enter recovery mode; try another
  cable or port. Device access needs root, which the scripts use via `sudo`.
- **TSS status=94 with a fresh build** — the iOS version may no longer be signed. Delete the
  `.ipsw` and run `./restore.sh` again to fetch the latest.

## License

MIT for these scripts. idevicerestore and libimobiledevice are LGPL-2.1 and are downloaded
and built, not redistributed.
