# LineageOS 22.2 (Android 15) for the RED Hydrogen One

Work in progress. Unlike our Android 11 port, which runs on RED's Android 9 vendor
partition and kernel, this one builds its own vendor partition and kernel (4.4.302).
RED's camera, 3D, modem, sensor and fingerprint files are still needed.

As in the rest of this repository there is **no ready-made ROM and no files from RED,
Leia, Qualcomm or Google**. Read [../docs/WARNINGS.md](../docs/WARNINGS.md) first.

## Status, 29 December 2026

One H1A1000 and one H1T1000 have run it. "Confirmed" means that a person used it,
on at least one of the two phones and not always on the newest build.

| Confirmed | Notes |
|---|---|
| Display, touch, speakers, microphone, vibration | vibration has no strength setting yet |
| 3D display, 3D boot animation with sound | |
| RED camera: photo, video, panorama, 3D photo and 3D video | uses the old HAL1 camera path, brought back for RED's apps only |
| Leia Player, RED File Manager, camera button | apps not included here |
| Calls, texts, LTE data, VoLTE | one carrier; the H1T1000 still needs a full check |
| IPv4 on IPv6-only mobile networks | H1T1000, on Koodo. Needs the vendor image of 1 January 2027 or later; before that, apps that need IPv4 could fail on mobile data. Not checked on the H1A1000 |
| Wi-Fi, Bluetooth, NFC, GPS, sensors, compass | |
| Wi-Fi hotspot | another device connected on both phones; its internet use was checked on the H1A1000. Needs the kernel patch of 28 December 2026 or later |
| Protected video (Widevine) | Prime Video plays on both phones, in standard definition (level L3; 960 x 400 for a widescreen film on the H1T1000). Other services were not tried |
| Fingerprint | H1A1000. Our H1T1000 has a broken reader, and starts normally without it |

Tested by us, but not by hand on every build: slow motion, time-lapse, RAW, burst,
HDR, Bokeh, front camera in dim light, storage encryption.

| Known problems | |
|---|---|
| Emergency calls | **untested, do not rely on this phone for them** |
| Wi-Fi on the H1A1000 | still loses 2.4 GHz now and then (5 to 8 of about 40 connections in the last tests). The H1T1000 lost 0 of 36 next to it. 5 GHz close to the router was not retested |
| 5 GHz hotspot | hard for other devices to find while the phone itself is connected to Wi-Fi on another 5 GHz channel. Turn the phone's Wi-Fi off, or set the hotspot to 2.4 GHz |
| Bluetooth | crashed in 4 of 31 starts because the chip was not ready; Android restarts it |
| Cameras at startup | in 1 of 16 starts the camera service failed once and had to restart; see HOW-IT-WORKS |
| Google certification | the phone is not Play Protect certified, so Wallet payments and some apps will not work |
| Not ported or not tried | video calling, Wi-Fi calling, USB-C monitor, rear connector |
| Second SIM | works on the H1T1000, IMEI and all. The H1A1000 shows no IMEI for it, most likely because that unit never had a second one programmed, not a fault of this build |

**Security:** the system has the Android fixes of December 2026. RED's drivers and
firmware are from 2018-2019 and have known holes. The bootloader only accepts a boot
image signed with a public test key, so relocking it protects less than usual.

## Layout

- `device/red/hydrogenone/`: device tree, based on LineageOS's Essential Phone tree
- `patches/`: changes to LineageOS projects; `BASES.txt` lists the commits they were made on
- `kernel-source/`: kernel patch
- `setup.sh`: does the whole build, step by step; see [from start to finish](docs/START-TO-FINISH.md)
- `manifest.xml`: the exact source versions that we used
- `apply.sh`: copies the device tree and applies the patches
- `tools/`: `prepare-stock.py` prepares RED's files, `make-ims.sh` makes the calling app, `sign-boot.py` signs the boot image
- `docs/`: [from start to finish](docs/START-TO-FINISH.md), [building](docs/BUILDING.md), [missing files](docs/PROPRIETARY-FILES.md),
  [signing keys](docs/SIGNING-KEYS.md), [installing and going back](docs/INSTALLING.md),
  [how it works](docs/HOW-IT-WORKS.md)
- [../docs/UNLOCKING.md](../docs/UNLOCKING.md): unlocking the bootloader
- [../docs/ANDROID9.md](../docs/ANDROID9.md): from Android 8.1 to 9, which is needed first
