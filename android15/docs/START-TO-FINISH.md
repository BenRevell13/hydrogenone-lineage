# From start to finish: Android 15 on your Hydrogen One

One page to follow from top to bottom. You copy commands into a terminal and compare what you see with
what is written here. You do not need to know how to program, but you do need patience: the
download and the build take many hours.

> **Not yet followed from beginning to end by anyone.** Most steps of the setup script were tried one by
> one, with copies of our own source; [what was and was not tested](#what-was-tested) is at the end. Expect to
> solve a problem or two.

**This erases your phone several times and can break it for good.** Read [the warnings](../../docs/WARNINGS.md)
first, all of it. Do not use your only phone.

## The plan

| Part | What happens | Touches the phone? |
|---|---|---|
| [1. Look at your phone](#1-look-at-your-phone) | find out which Android it has, and if it can be unlocked easily | reads only |
| [2. Get the files](#2-get-the-files) | this repository, and RED's Android 9 package | no |
| [3. Build Android 15](#3-build-android-15) | a script does nearly everything | no |
| [4. Back up, unlock, Android 9](#4-back-up-unlock-install-android-9) | by hand, carefully | **yes, erases it** |
| [5. Install Android 15](#5-install-android-15) | six commands | **yes, erases it** |
| [6. Check it](#6-check-it) | calls, Wi-Fi, cameras | no |

Building comes before unlocking on purpose. If the build does not work out, your phone is still as it was.

## What you need

- A RED Hydrogen One that is yours (H1A1000 or H1T1000). Nobody has told us about a Verizon phone.
- A computer with an Intel or AMD processor, **32 GB of memory** and **400 GB of free space**, best on an SSD.
- **Linux on that computer.** We use Fedora. The script also knows Ubuntu and Debian, but we have not tried it
  there. A virtual machine or Windows with WSL is untested too.
- Internet without a data limit. The source is a very large download.
- A good USB cable, straight into the computer, and a USB stick for your backups and keys.

Lines in grey boxes are commands. Copy one box at a time into a terminal, press Enter, and wait until it is
done. `~` means your home folder.

## 1. Look at your phone

On the phone: Settings > About phone, tap the build number seven times. In Developer options switch on
**USB debugging**, connect the cable, and allow the computer when the phone asks.

Install the two phone tools:

    sudo dnf install android-tools                                     # Fedora
    sudo apt install adb fastboot android-sdk-platform-tools-common   # Ubuntu, Debian

Then:

    adb devices
    adb shell getprop ro.build.display.id

The first must show one line that ends in `device`. `unauthorized` means that you still have to allow it on the
phone. An empty list means another cable or port.

Write down the second answer, the build number. If it contains `.082ho.01.00.10r.118`, you already have the right
Android 9. Anything else, Android 8.1 included, means that you install Android 9 in part 4.

Now ask whether the bootloader is open. This changes nothing:

    adb reboot bootloader
    fastboot getvar unlocked
    fastboot reboot

| Answer | What it means for part 4 |
|---|---|
| `unlocked: yes` | already unlocked |
| `unlocked: no` | can be unlocked with normal commands |
| `Need active code to use fastboot` | needs the more dangerous EDL flash first |

If `fastboot` waits forever for a device on Ubuntu or Debian, press Ctrl+C and try `sudo fastboot`.
If the phone does not restart, hold Power until it does.

## 2. Get the files

**This repository:**

    sudo dnf install git          # Fedora
    sudo apt install git          # Ubuntu, Debian

    git clone https://github.com/BenRevell13/hydrogenone-lineage ~/hydrogenone-lineage
    mkdir -p ~/hydrogenone/red-android9 ~/hydrogenone/extra-apps

The work happens in `~/hydrogenone`. To use another disk, see [Another folder](#another-folder).

**RED's Android 9 package**, called `H1A1000.082ho.01.00.10r.118_userdebug_fastboot`. It is for both models.
It belongs to RED, so we cannot share it. [ANDROID9.md](../../docs/ANDROID9.md#what-you-need) says where a copy can be
found; that is not an official source. Unpack it into `~/hydrogenone/red-android9`. Folders inside it are fine.
If your file manager cannot open it, install `unar` in the same way as `git` above, and type:

    unar -o ~/hydrogenone/red-android9 /path/to/the/downloaded/file

Check it. Every line must say `OK`:

    cd "$(dirname "$(find ~/hydrogenone/red-android9 -name flash_a2h_linux.sh | head -1)")"
    sha256sum -c ~/hydrogenone-lineage/docs/android9-118.sha256

**If one line does not say `OK`, do not use the package.** Download it again or find another copy.

**Two apps, if you want them.** Put them in `~/hydrogenone/extra-apps`. Without them the script goes on and
says what it left out.

| App | Where from | Without it |
|---|---|---|
| RED's camera 3.9.10 | your own phone, if it has that version: see below | no RED camera, no 3D photos or video |
| MPV 3D | the [author's release of 2022-10-30](https://github.com/jakedowns/mpv-android/releases/tag/mpv-3d-2022-10-30) | no 3D video player |

To copy the camera from your phone:

    adb shell dumpsys package com.cloudminds.camera | grep versionName
    adb pull "$(adb shell pm path com.cloudminds.camera | head -1 | cut -d: -f2 | tr -d '\r')" ~/hydrogenone/extra-apps/CloudMindsCamera.apk

The first line should say `3.9.10`. The script compares checksums and leaves out any other version. Do this
now, because part 4 erases the phone.

## 3. Build Android 15

One script does this part in nine steps. It never touches the phone.

    cd ~/hydrogenone-lineage/android15
    ./setup.sh

It shows a list, with an arrow at the next step:

      --> check     is this computer good enough?
      [ ] packages  install the programs that the build needs
      ...

**Run this, and again after each step, until every line has an `[x]`:**

    ./setup.sh next

Each step ends with `is done` and the list. If it ends with `STOPPED`, read the lines below that word: they say
what is wrong and what to run. Repeating a step is safe. It keeps what it already has.

| Step | What you should see | Time |
|---|---|---|
| `check` | lines that start with `ok`. `NO` means that the computer does not meet the needs | seconds |
| `packages` | the exact install command; answer `y`, then your password | minutes |
| `source` | long lists of project names | hours, depends on your internet |
| `patch` | `patched frameworks/base` and 12 more, then `patched the kernel` | a minute |
| `kernel` | many lines with `CC` | 2 minutes on our fast computer |
| `files` | three `OK` lines, `made ...`, `No file is missing.`, and at the end `made ... ims-hydrogenone.apk` | a few minutes |
| `keys` | `made releasekey` and 8 more | seconds |
| `build` | a counter such as `[ 12% 15034/121000]` | hours |
| `sign` | `yes` for your keys, then three images | a minute |

After `keys`, **copy `~/.android-certs/hydrogenone` to your USB stick.** You need the same keys for every later
update. Without them, an update means erasing the phone again. Never give them to anyone.

During `build`, close your browser and other big programs, and do not let the computer sleep. It uses up to
22 GB of memory for a while and can seem to stand still; that is normal.

At the end, `~/hydrogenone/images` contains:

    boot-signed.img   vendor.img   system.img   SHA256SUMS

### If the build stops

| What you see | What to do |
|---|---|
| `Killed`, or the computer freezes | too little memory. Close other programs, then `H1_JOBS=2 ./setup.sh build` |
| `No space left on device` | free some space, then run the step again |
| the download fails again and again | wait an hour and run `./setup.sh source` again |
| `does not fit` in step `patch` | the source has other changes in it. Follow the line that the script prints |
| something else | open an issue with the first lines that contain `error`. The logs are in `~/hydrogenone/logs`; remove your user name from them |

### Another folder

If your home folder is too small, choose a folder on a Linux disk (ext4 or btrfs, not NTFS or exFAT):

    export H1_WORK=/path/to/big/disk/hydrogenone

Type that line again in every new terminal before you use the script, and read `~/hydrogenone` on
this page as that folder.

## 4. Back up, unlock, install Android 9

**From here on you can lose data or break the phone.** There is no script for this on purpose: read each line before you
run it. Copy everything you want to keep off the phone first.

Do these in this order. Each page says what you must see and when to stop.

1. **[UNLOCKING.md](../../docs/UNLOCKING.md), steps 1 to 5: the backup.** For everyone, also with an unlocked phone.
   Do not skip it. The partition `ftd` holds the calibration of your own 3D cameras and nobody can
   give you another. The programmer file that it asks for, `prog_ufs_firehose_8998_ddr.elf`, is in RED's package
   from part 2.
2. **Copy the backup to your USB stick.** Keep it private: it contains your IMEI.
3. **Steps 6 and 7: only if part 1 answered `Need active code`.** This is the most dangerous step of all.
4. **Step 8: unlock.** Not needed if `fastboot getvar unlocked` says `yes`, but try `unlock_critical` also then.
5. **[ANDROID9.md](../../docs/ANDROID9.md): install RED's Android 9**, unless your phone already has build `.118`.

**Do not go on until all of this is true:**

- [ ] `adb shell getprop ro.build.display.id` says `H1A1000.082ho.01.00.10r.118`
- [ ] `fastboot getvar unlocked` says `yes`
- [ ] calls, mobile data, Wi-Fi and the cameras work in Android 9
- [ ] the backup, with `ftd`, is in two places

## 5. Install Android 15

[INSTALLING.md](INSTALLING.md) has the reasons and what to do when it goes wrong. Keep it open. Go through its
list "Before" now, also the test that **Android 9 starts from slot A**: that is your way back.

Charge the phone to 60 %, connect only this phone, hold Power and Volume Down for the bootloader, then:

    cd ~/hydrogenone/images
    sha256sum -c SHA256SUMS
    fastboot getvar unlocked
    fastboot getvar product

Expected: three times `OK`, then `unlocked: yes` and `product: HydrogenONE`. If anything differs, stop.

    fastboot flash boot_b boot-signed.img
    fastboot flash vendor_b vendor.img
    fastboot flash system_b system.img
    fastboot --set-active=b

Every command must end with `OKAY` or `Finished`. A warning about an `avb footer` is normal. If one
fails, do **not** restart the phone; run that line again.

**The next line erases all data on the phone.** Never put another name in the place of `userdata`.

    fastboot erase userdata
    fastboot reboot

The phone shows a warning about the unlocked bootloader, the RED logo and then the animation. The first
start takes a few minutes. If the animation is still there after 15 minutes, see "If it does not start" in
[INSTALLING.md](INSTALLING.md#if-it-does-not-start).

## 6. Check it

- [ ] a call in both directions, and a text. **Do not rely on this phone for emergency calls**
- [ ] mobile data with Wi-Fi off
- [ ] Wi-Fi, Bluetooth, sound
- [ ] the cameras
- [ ] fingerprint and screen lock

[The list of what works](../README.md) says what to expect. Leave the bootloader unlocked: **never run
`fastboot flashing lock`.**

Google apps are not included, and this guide does not cover them.

## Updating later

    cd ~/hydrogenone-lineage && git pull

Our changes are applied only once, so an update starts by taking them out of the source:

    cd ~/hydrogenone-lineage/android15
    ./setup.sh reset

It also throws away anything that you changed in the source yourself, so it asks first.

Then `./setup.sh next` until all is done; most of the download is kept. Install as in part 5, but
**without** `fastboot erase userdata`. Your data stays. Back it up anyway.

## What was tested

On 1 and 2 January 2027 we followed part 3 from the start: a new copy of this repository, an empty folder, and the
script's own downloads. Every step finished on the first try, on Fedora 44 with a Ryzen 9 5950X, 32 GB of memory and an
ordinary hard disk:

| Step | Time | Result |
|---|---|---|
| `packages` | | worked, but most packages were already on that computer, and so was `repo` |
| `source` | 1 hour | 163 GB on disk. Your connection decides the time |
| `patch`, `kernel`, `files`, `keys` | 9 minutes | with both optional apps |
| `build` | 6 hours | with the normal 4 jobs |
| `sign` | seconds | three images; the system is signed with the new keys |

All of it together took 262 GB. We compared the images with the ones that we made ourselves before. The differences
we found are the ones to expect: keys, dates, folder names, compiler details, our own camera app and the Google apps,
which are only in ours. The first run used plain dark background pictures; the script now makes the carbon texture from
RED's wallpaper, and we ran `files`, `keys`, `build` and `sign` again with that.

**Not tested:**

- **These images have not been on a phone.** Our phones run builds from the same source, made by hand.
- The calling app is made in another way than ours. It has the same classes and methods, but this copy has not been on
  a phone either.
- A full build without the RED camera and MPV 3D. Only the planning stage was run without them.
- Ubuntu: we only checked that the package names exist (24.04).
- Parts 4 and 5 were done by us by hand, on two phones; see the pages themselves.

Debian was not checked at all. If something here is wrong or unclear, please open an issue.
