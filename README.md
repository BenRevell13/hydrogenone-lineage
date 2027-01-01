# LineageOS for the RED Hydrogen One: Android 15 and Android 11

An unofficial, work-in-progress port of LineageOS to the RED Hydrogen One
(`hydrogenone`, Snapdragon 835 / msm8998), including its glasses-free 3D display
and 3D camera. RED stopped updating the phone at Android 9.

This repository holds our source changes only. It contains **no ready-made ROM
and no files from RED, Leia, Qualcomm or Google**; see
[docs/PROPRIETARY-FILES.md](docs/PROPRIETARY-FILES.md).

**This is a development project. Flashing can erase or break your phone. Read
[docs/WARNINGS.md](docs/WARNINGS.md) first, all of it.**

## Start here

Everything has to be built by you, from source and from files of your own phone.

**[From start to finish](android15/docs/START-TO-FINISH.md) is one guide for the whole way to Android 15**, with
commands to copy and a script that does the building. You need Linux, 32 GB of memory and 400 GB of free space.

The pages behind it, in this order:

1. [Warnings](docs/WARNINGS.md): data loss, and what can break the phone
2. [Unlocking the bootloader](docs/UNLOCKING.md), with the backups. Some phones, such as the H1T1000, need
   a flash through EDL for this; not all do
3. [Installing RED's Android 9](docs/ANDROID9.md). **Most phones still have Android 8.1. Android 15 and 11
   both need 9 first**
4. [Building Android 15](android15/docs/BUILDING.md), with
   [the missing files](android15/docs/PROPRIETARY-FILES.md) and
   [your own signing keys](android15/docs/SIGNING-KEYS.md)
5. [Installing it, and going back](android15/docs/INSTALLING.md)

Nobody has done all of this from this repository alone yet. If you are the first, please open an
issue about what was wrong or missing.

## Two versions

| | Where | State |
|---|---|---|
| **Android 15** (LineageOS 22.2) | [android15/](android15/README.md) | current work, in use on an H1T1000 and an H1A1000 |
| **Android 11** (LineageOS 18.1) | the rest of this repository | last updated 19 December 2026; a few later fixes are not here yet |

Everything below is about Android 11, unless it says otherwise.

## Android 11 status

Tested on one H1A1000 with the stock Android 9 vendor partition. It runs on RED's own
kernel or on our experimental source-built one, see [kernel-source/](kernel-source/README.md).

| Works | Notes |
|---|---|
| 3D display, 3D boot animation | Leia service re-implemented in the Android 11 framework |
| RED camera, 3D/4V photo and video, 4K video | RED's own app; calibration is read from `ftd` |
| Calls, LTE data, earpiece, speakerphone | |
| VoLTE | RED's Android 9 IMS app, patched; tested on one carrier |
| Fingerprint, screen lock, storage encryption | |
| Two-stage camera button, NFC tag reading | |
| Wi-Fi, sound, front notification light while charging | |
| Memory card (exFAT) | |
| RED's File Manager, MPV 3D video player | apps not included here |

| Not working or not tested | |
|---|---|
| Video calling, Wi-Fi calling | not ported |
| Emergency calls over VoLTE | **untested, do not rely on this phone for them** |
| Automatic brightness in 3D mode | RED's version is not ported |
| Monitor over USB-C | picture only, with temporary settings; see [docs/MONITOR.md](docs/MONITOR.md) |
| Rear pogo connector | driver written, **never run on a phone**; see kernel-source/README.md |
| NFC payments, second SIM, H1T1000 model | untested |

**Security:** the Android code gets LineageOS's fixes, but the drivers and
firmware, and the kernel unless you use ours, are RED's from 2018-2019 and have known holes. Settings shows the
official patch date as April 2019 on purpose; docs/HOW-IT-WORKS.md explains why.

## Layout

- `android15/`: the Android 15 port, with its own device tree, patches, kernel patch and docs
- `device/red/hydrogenone/`: device tree
- `patches/`: changes to LineageOS projects. `BASES.txt` lists the commits they were made on.
- `kernel-source/`: patch, settings and scripts for the source-built kernel
- `tools/`: scripts for editing the vendor image, the RED launcher and the IMS app, and for checking a bootloader file
- `apply.sh`: copies the device tree and applies the patches
- `docs/`: warnings, unlocking, building Android 11, design notes, missing files, newer Android versions

## Help wanted

1. **Kernel source.** We are looking for the source of the stock `4.4.153` kernel.
   As far as we know RED does not have it: CloudMinds, which developed the phone's
   software, did, and people who asked them have had no reply. If you have any part
   of it, please open an issue.
2. msm8998 experience: the open problems in [android15/](android15/README.md).
3. Testers with an H1T1000 or another carrier.

## Licence

Our own files are under the Apache License 2.0 (`LICENSE`). Each patch is under the
licence of the project that it changes. Not affiliated with RED, Leia or LineageOS.
