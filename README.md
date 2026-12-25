# reset-iphone

Erase-restore an iPhone or iPad (e.g. forgotten passcode) from **Arch Linux**, with no Mac and no iTunes.
One script sets everything up and restores; one script removes every trace.

```bash
git clone https://github.com/kaiwester/reset-iphone.git && cd reset-iphone
./bootstrap.sh
```

> **This erases everything on the device.** Afterwards the device still asks for the Apple ID
> it was signed in with (Activation Lock). This tool does not and cannot bypass that.

## What `bootstrap.sh` does

1. Installs `usbmuxd`, build tools and `libirecovery` (AUR), and records every package it adds.
2. Builds [idevicerestore](https://github.com/libimobiledevice/idevicerestore) from git into
   `./build`. Nothing is installed system-wide.
3. Shows how to enter recovery mode and waits until the device appears.
4. Erase-restores the device with the latest signed iOS. The download is 7–12 GB and lands
   in this folder. If an `.ipsw` is already here, it uses that instead.
5. Offers to run `./teardown.sh`.

You can re-run it at any point; steps that already finished are skipped. Extra arguments go
to `idevicerestore`, for example `./bootstrap.sh --debug`.

**Recovery mode** (iPhone 8 and newer), with the cable plugged in: press and release Volume Up,
press and release Volume Down, then hold the Side button until the cable/computer screen
appears. The device may leave recovery mode during the long download. If it does, put it back
before the download finishes.

## Undo

```bash
./teardown.sh          # asks before deleting firmware
./teardown.sh --yes    # deletes everything without asking
```

This removes only the packages `bootstrap.sh` installed (packages you already had are kept),
stops `usbmuxd` if it wasn't running before, and deletes `./build` and the firmware files
(about 20 GB).

## Requirements

- Arch Linux or a derivative (e.g. Omarchy), with `sudo`
- `yay` or `paru`
- A USB cable and about 25 GB of free disk space

## Why build from source?

The packaged idevicerestore 1.0.0 (2024) is refused by Apple's signing server for current iOS:

```
TSS server returned: STATUS=94&MESSAGE=This device isn't eligible for the requested build.
```

Current git builds against the stock Arch libraries and works. The AUR `idevicerestore-git`
package is avoided on purpose: it replaces six system libraries with `-git` builds that
conflict with the repo packages. If upstream HEAD ever breaks, pin a known-good commit:
`IDEVICERESTORE_REF=1e04e19 ./bootstrap.sh`.

Tested on an iPhone 12 Pro (`iPhone13,3`) with iOS 27.3.1 and idevicerestore `1e04e19`, December 2026.

## Troubleshooting

- **Stuck waiting for the device:** check the cable and port, and re-enter recovery mode.
- **TSS status=94:** that iOS version is no longer signed. Delete the `.ipsw` and run again.
- **Build failed:** see `build/build.log`.

## Contributing

`main` is protected, so every change goes through a pull request:

1. Open an issue describing the bug or idea.
2. Fork the repo, make the change on a branch, and open a PR whose description says `Closes #<issue>`.
3. The `linked-issue` check must pass and the maintainer must approve it before it can merge.

## License

MIT for these scripts. idevicerestore and libimobiledevice are LGPL-2.1; they are downloaded
and built, not redistributed.
