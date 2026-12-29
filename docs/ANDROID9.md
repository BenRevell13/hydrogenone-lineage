# Installing RED's Android 9

**This erases the phone and replaces its low-level bootloader. Read [WARNINGS.md](WARNINGS.md) first.**

Most Hydrogen Ones still have Android 8.1. RED's Android 9 came out after the project was shut down, and
many phones never got it. **Both the Android 15 and the Android 11 port need Android 9 first:** they
use its modem, security and other firmware, and are built with files from it.

Check what you have:

    adb shell getprop ro.build.display.id

If it says `H1A1000.082ho.01.00.10r.118`, you already have the right version: go to [Next](#next).

**How far this is tested:** we did it this way on one H1T1000, after unlocking it. That phone had
Android 8.1, build `H1T1000.018ho.01.01.01r.286`. Our H1A1000 runs the same Android 9 package. Nobody has told us
about a Verizon phone.

## What you need

- A phone that is unlocked, both normally and "critical", and the backup, `ftd` included, in two
  places. See [UNLOCKING.md](UNLOCKING.md). A locked phone refuses all of this.
- RED's package `H1A1000.082ho.01.00.10r.118_userdebug_fastboot`. It is RED's, so we cannot share it.
  A forum user lists copies of RED's firmware, this build included, in
  [this XDA post](https://xdaforums.com/t/stock-rom-for-red-hydrogen-one.4787738/#post-90586098).
  **It is not an official source.** The copy of this build that we downloaded there on 29 December 2026 was
  identical to ours, but the files can change, so do not skip the checksums in step 1. Take only the build
  named here, whatever the post says about matching your build number. There is one package for both models; on an H1T1000 our Android 15 and 11
  still show the right model name.

It is a `userdebug` build, made for testing. It is less protected than a normal one, so do not
use it as your daily system.

## 1. Check the files

In the folder of the package that contains `flash_a2h_linux.sh`:

    sha256sum -c /path/to/this/repository/docs/android9-118.sha256

**Every line must say `OK`.** If one does not, stop: a damaged or changed bootloader file can break the phone for
good.

## 2. Install

Know what RED's script does: it erases and writes both slots, and replaces nearly all firmware, including
XBL and ABL. It leaves `ftd`, `persist`, the modem's own data and the partition table alone. **Do not use
the `rawprogram` or `gpt` files of the package**; they can overwrite those.

- Charge the phone to at least 60 %. Use a good cable straight into the computer, and keep the computer awake.
- Connect only this phone, with USB debugging on. The script does not ask which phone it should use.

Then, in the same folder:

    bash flash_a2h_linux.sh

It restarts the phone into the bootloader by itself and takes a while. **Do not unplug the phone or press
anything on it until it says `Finish flashing`.**

If it stops at an error, **do not restart the phone**. It may have half a bootloader now. Leave it
in the bootloader, check the cable, and run the script again from the start (its first line then only
prints an `adb` error).

## 3. Wipe from recovery

The package brings a ready-made data image for a 128 GB phone, so a 256 GB H1T1000 shows only half its space.
Wiping from RED's own recovery fixes that. It also helps if Android 9 stays at the animation.

1. Hold Power and Volume Down for the bootloader, and choose "Recovery mode" with the volume keys and Power.
2. Choose "Wipe data/factory reset", then "Reboot system now".

Do **not** use `fastboot format:ext4 userdata`. On our phone Android 9 then stayed at the animation for an
hour.

## 4. Check

    adb shell getprop ro.build.display.id     # H1A1000.082ho.01.00.10r.118
    adb shell df -h /data

Then, in the bootloader:

    fastboot getvar unlocked                  # must say: yes

- Try calls, mobile data, Wi-Fi and the cameras now, 3D included. If something does not work here, it
  will not work in Android 15 either.
- The script puts the same bootloader in both slots. On our phone it still accepted fastboot after the unlock.
- Never run `fastboot flashing lock`.

## Going back to 8.1

We have not tried it. You would need RED's 8.1 package for your model. The one in the XDA post above,
`H1A1000.018ho.01.01.01r.286`, is for the H1A1000. Its bootloader has the "active code" lock, and it is
written over EDL, not fastboot. Older firmware on a phone that has had
newer firmware can fail to start, so do not count on it.

## Next

- Android 15: [../android15/docs/BUILDING.md](../android15/docs/BUILDING.md)
- Android 11: [BUILDING.md](BUILDING.md)
