# Read this before you touch your phone

**These steps can erase everything on your phone and can break it for good.** This is a
hobby project that has run on two phones. There is no warranty and no support line, and nobody
can promise to repair your phone. Everything you do is at your own risk. Do not use your only phone.

## You will lose your data

- **Unlocking erases the phone.** So does locking it again.
- **Installing RED's Android 9 erases it again**, and most phones need that step first.
- **Installing Android 15 erases it once more**, and so does going back to Android 9 or 11.
- Changing the signing keys of a build that you made means erasing it again.
- Copy your photos, messages, two-factor codes and app data to another device first, and open
  a few of the copies to be sure that they work.
- Before unlocking, remove the screen lock and your Google account, so that the phone does not
  ask for the old account afterwards.

## You can break the phone

- **A bad bootloader (ABL or XBL) can leave a phone that does not start at all.** The only way back
  is then Qualcomm's emergency mode (EDL), with a programmer file that RED's phone accepts. If your
  phone no longer enters EDL either, we know of no home repair.
- In EDL, never write XBL, and never write ABL to a slot that is not active. Never write a file from
  another kind of phone.
- RED's Android 9 package replaces XBL and ABL in both slots. This is the one exception, and the riskiest
  moment of all: check every file first and do not interrupt it. See [ANDROID9.md](ANDROID9.md).
- Never use `erase`, a whole-disk write or a "flash everything" script in EDL. Some of RED's
  factory scripts also overwrite partitions that hold data of your own phone.
- Do not unplug the cable or let the computer sleep while something is being written. Charge the
  phone to at least 60 % first.

## Partitions that cannot be replaced

| Partition | Why |
|---|---|
| `ftd` | factory calibration of **your** 3D cameras. Different on every phone, cannot be recreated |
| `modemst1`, `modemst2`, `fsg`, `fsc` | mobile network identity and calibration |
| `persist`, `deviceinfo`, `devinfo`, `sec`, `ssd`, `keystore` | sensor calibration, model, lock state, keys |

Never erase or write these, and **never put one phone's copy on another phone**. Back them up before
anything else, and keep a copy that is not on the phone. The backups contain your IMEI and serial
number: never post them, or send them to someone who offers help.

## Do not lock the bootloader again

Locking erases the phone. While it is locked it cannot be flashed, erased or switched to the other
slot, so if the changed system does not start you are left with EDL. We have not
tried it. RED's bootloader also only accepts a boot image signed with a **public** test key,
so locking would protect less than on a normal phone.

## Living with it

- **Do not rely on this phone for emergency calls.** They are untested.
- An unlocked phone gives a thief with a cable more to work with. RED's drivers and firmware are
  from 2018-2019 and have known security holes.
- Google Play Protect does not certify it. Wallet payments and some banking apps will not work.
- Android 11 only: do not raise the Android version or patch date in the boot image or in
  `build/make`. Encrypted storage then no longer opens.
- Keep RED's Android 9 in the other slot, so that you have something to go back to.

## Before you start

- [ ] My data is copied, and I opened some of the copies.
- [ ] I have another phone for calls.
- [ ] I backed up the partitions above, checked the files, and keep a copy off the phone.
- [ ] I know which slot is active.
- [ ] My phone enters EDL with the buttons, not only with `adb reboot edl`.
- [ ] I read the whole guide, including "If something goes wrong".
