# Installing Android 15

**This erases the phone.** Read [../../docs/WARNINGS.md](../../docs/WARNINGS.md) first. The
bootloader must be unlocked, both normally and "critical"; see
[../../docs/UNLOCKING.md](../../docs/UNLOCKING.md).

**Do not install this over Android 8.1.** It needs the firmware of RED's Android 9, which most phones never
got. Install that first: [../../docs/ANDROID9.md](../../docs/ANDROID9.md).

We install to slot B and leave RED's Android 9 in slot A. You need `boot-signed.img`, `vendor.img` and
`system.img` from [BUILDING.md](BUILDING.md).

## Before

- [ ] My data is copied off the phone.
- [ ] I have the backup from UNLOCKING.md, **including `ftd`**, in two places.
- [ ] `adb shell getprop ro.build.display.id` says `H1A1000.082ho.01.00.10r.118`.
- [ ] I installed that version with RED's package, so both slots have its bootloader. A slot with an
      older one can refuse fastboot, and then you cannot switch back.
- [ ] Android 9 starts from slot A. If your phone uses slot B now, test it: `fastboot --set-active=a`,
      `fastboot reboot`. If slot A does not start, you have nothing to go back to; stop.
- [ ] The battery is at least 60 % full.
- [ ] Only this phone is connected.

## Install

Hold Power and Volume Down for the bootloader, then:

    fastboot getvar unlocked              # must say: yes
    fastboot getvar product               # must say: HydrogenONE

    fastboot flash boot_b boot-signed.img
    fastboot flash vendor_b vendor.img
    fastboot flash system_b system.img
    fastboot --set-active=b

Every line must end with `OKAY`. If one fails, do not restart; run that line again.

**The next line erases all your data:**

    fastboot erase userdata
    fastboot reboot

Only `userdata` may be erased. Never erase `ftd`, `persist`, `modemst1`, `modemst2` or anything else.
Do not flash a ready-made `userdata` image and do not use `fastboot format`: Android formats the
storage itself, and a 256 GB phone then shows all its space.

The first start took a few minutes on our phones.

## Updating later

With a newer build that is signed with **the same keys**, flash the three images again and leave out
`fastboot erase userdata`. Your data stays. Back it up anyway.

## If it does not start

The bootloader counts failed starts. After about seven it can switch to the other slot by itself.
Android 9 must not run on Android 15's data, so do not let it loop.

1. Hold Power and Volume Down for the bootloader.
2. `fastboot getvar current-slot`. If it says `a`, set it back with `fastboot --set-active=b`, which also
   resets the counter.
3. Stopped at the RED logo: usually the boot image. Is it the signed one?
4. Stopped at the animation after changing keys or coming from another Android: `fastboot erase userdata`.
5. For a log, build `userdebug` and use `adb logcat` as soon as the animation shows.

## Going back to Android 9

**This also erases the phone.**

    fastboot --set-active=a
    fastboot erase userdata
    fastboot reboot

If Android 9 keeps restarting or stays at the logo, start RED's recovery from the bootloader menu and
choose "Wipe data/factory reset". It needed that on our phone.

Leave the bootloader unlocked, also with Android 9.
