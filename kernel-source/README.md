# Source-built kernel (4.4.302)

**Experimental.** It replaces RED's 4.4.153 binary. Tested on one H1A1000 with this
Android 11 build. The current version has only been used for a short time.

| Confirmed by a person | Not tried yet |
|---|---|
| calls with earpiece, speaker and microphone | battery life and stability over days |
| Wi-Fi, exFAT cards | **the rear connector driver** |
| cameras, 3D video, fingerprint, Bluetooth audio (on slightly earlier builds) | |

Known gaps: RED's `/proc` entries for the factory
addresses and model, and now and then a "Write profile error: 5" from the speaker amplifier
driver, which did not affect the sound.

## Base

`hydrogenone.patch` applies to
[LineageOS/android_kernel_essential_msm8998](https://github.com/LineageOS/android_kernel_essential_msm8998),
branch `lineage-22.2`, commit `24b964c404b664cd68f903825f5414d3aad09e48`.

`red.fragment` is added to the stock kernel's configuration, which your own phone
gives you in `/proc/config.gz`. It builds Wi-Fi into the kernel and switches off the
debugging that RED left on.

## What the patch adds, and where it came from

| Part | Source |
|---|---|
| TFA9894 speaker amplifiers | NXP driver v6.5.5 from TechNexion/tfa98xx (`tn-DIN_v6.5.5`), GPLv2 |
| Synaptics DSX touch | LineageOS/android_kernel_xiaomi_sdm660 (`synaptics_dsx_e7s`) |
| `xt_qtaguid` | Code Aurora msm-4.4 kernel |
| Sound card `msm8998.c` | Code Aurora msm-4.4 kernel, with the amplifiers added |
| Fingerprint `fpc1020` | Google's Pixel 2 kernel, changed to match RED's interface |
| LM36923H 3D backlight | written by us from the behaviour of the stock kernel |
| Rear connector `hydrogen_smartport` | written by us from the behaviour of the stock kernel |

## Rear connector

38 contacts in staggered rows of 13, 12 and 13. RED released no accessory for it. The
software side has accessory detection and an ID voltage, power out and in, a serial
port, PCIe and a camera reset line. **Which contact does what, and at which voltage, is
unknown, so do not connect anything.** The driver builds but has not been run on a phone
yet. It keeps the stock `/sys/class/smartp/smartctrl` files, starts with every output
off and never enables power out and power in together. To leave it out, remove
`CONFIG_HYDROGEN_SMARTPORT` from `red.fragment`.

## Things that cost us time

- **Size:** the kernel may use at most 51.9 MB in memory. The bootloader puts the device
  tree right after it, and a bigger kernel stops at the RED logo. `pack.sh` checks this.
- **Microphone:** NXP's driver adds inputs called DMIC1 to DMIC4. The sound codec's real
  microphones have the same names, so their power went to the wrong ones and recordings
  were silent. The patch removes NXP's.
- **Cameras:** `MAX_POWER_CONFIG` must be 16. RED's camera programs use that size.
- **Compressed audio:** `msm-dai-fe.c` and `soc-compress.c` need small changes, or the
  sound card crashes or is refused at start.
- **Amplifier firmware** is in `/vendor/etc/firmware`; the `system/core` patch adds that path.
- Do not read the whole `asoc` folder in debugfs, or `gpio` and the `pinctrl` pin lists.
  Each of them crashed or froze the phone once.

## Building

    git apply /path/to/hydrogenone.patch          # in the kernel source
    ./build.sh KERNEL STOCK_CONFIG ANDROID OUT
    ./pack.sh OUT STOCK_BOOT DTB_DIR ANDROID new-boot.img

These scripts are cleaned-up copies of ours. The stock boot image and the device trees at
the end of its kernel are not included. **Keep a backup of your boot partition first.** If the
RED logo keeps looping, hold Volume Down during a restart to reach fastboot and flash it back.
