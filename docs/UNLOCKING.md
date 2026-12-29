# Unlocking the bootloader

**This erases the phone and can break it. Read [WARNINGS.md](WARNINGS.md) first.** Only do this to a
phone that you own.

## Do you need the EDL flash?

**Not every phone does.** We think that only the open-market (unlocked) versions, such as the H1T1000, have
the bootloader that asks for a code. We have not confirmed that for every version, so let your own phone
answer. This changes nothing on it:

    adb reboot bootloader
    fastboot getvar unlocked
    fastboot reboot

If the phone refuses the last command too, hold Power until it restarts.

| Answer | What to do |
|---|---|
| `Need active code to use fastboot` | you need the EDL flash: follow every step |
| `unlocked: no` | you do **not** need it: do steps 1 to 5 for the backup, **skip steps 6 and 7**, go on with step 8 |
| `unlocked: yes` | it is already unlocked. Do steps 1 to 5 for the backup, then try `fastboot flashing unlock_critical` as in step 8 |

Skip the flash if you can: writing the bootloader is the most dangerous part of this page. Without it
you do not need the Verizon file either. The backup is for everyone.

## What the EDL flash does

RED's own bootloader refused every fastboot command on our H1T1000:

    FAILED (remote: 'Need active code to use fastboot')

The bootloader of the Verizon version of the Hydrogen One does not ask for a code, and the phone
accepts it because it is signed under the same chain. Writing it **does not unlock the phone by
itself**. It makes fastboot work, and fastboot then unlocks the phone.

This works from the Android 8.1 that most phones still have. You do not need Android 9 for it; that comes
afterwards.

**How far this is tested:** we did it on one H1T1000 with Android 8.1, whose active slot was B, and a user of the
h4vuser.net forum reported the same idea before us. It was not tried by us on a locked H1A1000 or a
Verizon phone. The Verizon file we used came from the package **`H1A1000.010ho.01.01.01r.109`** (VZW,
July 2019); its `abl.img` is exactly 1 MiB and, like RED's own, carries no "active code" text.

### A possible alternative: RED's own Android 9 bootloader

RED's Android 9 package (`H1A1000.082ho.01.00.10r.118`, see [ANDROID9.md](ANDROID9.md)) contains its own
`abl.elf` **and** the `prog_ufs_firehose_8998_ddr.elf` programmer, so everything for the EDL write is in one
place. That `abl.elf` is the one both of our phones run today, and it accepts fastboot; `check-abl.py` finds no
"active code" text in it. Writing RED's exact-match file for this phone is less likely to go wrong than writing
another model's.

**This path is untested.** On our H1T1000 that `abl.elf` only ever ran *after* the phone was already unlocked,
so we do not know whether writing it to a phone that still answers "Need active code" makes fastboot work. It
might simply be refused, as a forum user found when restoring their phone's original bootloader. If you try it,
use the `.118` `abl.elf` in place of the Verizon `abl.img` everywhere below, and keep every backup and every
caution. If fastboot still refuses afterwards, you are no worse off: write your own `abl` backup back and look
for the Verizon file instead.

## What you need

- A Linux computer with `adb` and `fastboot`, and a good cable straight into a USB port
  (USB 2.0 if there is one, no hub).
- [bkerler/edl](https://github.com/bkerler/edl). We used version 3.62.
- `prog_ufs_firehose_8998_ddr.elf`, the signed programmer. It is part of RED's stock firmware package.
- Only for the EDL flash: an `abl.img` (or `abl.elf`) that accepts fastboot. Either the Verizon Hydrogen
  One firmware (we used `H1A1000.010ho.01.01.01r.109`), or RED's Android 9 package for this phone (see the
  alternative above).

The last two belong to RED and Qualcomm, so we cannot share them. A forum user lists copies of RED's
firmware, both builds above included, in
[this XDA post](https://xdaforums.com/t/stock-rom-for-red-hydrogen-one.4787738/#post-90586098).
**It is not an official source.** The copies of these two builds that we downloaded there on
29 December 2026 were identical to ours, but the files can change, and files from strangers can be wrong or tampered with. The phone checks the signature, but a signed file for
another phone can still stop yours from starting. Compare what you get with the files we have:

- Android 9 package: [android9-118.sha256](android9-118.sha256)
- `abl.img` of the Verizon package `.109`, SHA-256:
  `14fab4d2f7f0100081d75458555710704fdbfe1c9f1c68a507d48721edb9f529`

If a checksum differs, do not flash the file.

## 1. Prepare the computer

    git clone https://github.com/bkerler/edl && cd edl
    git submodule update --init --recursive
    python3 -m venv .venv && . .venv/bin/activate
    pip install .
    sudo systemctl stop ModemManager      # it can grab the phone in EDL mode

Then make a folder for the backups and set two shortcuts, in the terminal that you will use for
everything below:

    mkdir -p ~/h1-backup && cd ~/h1-backup
    E="sudo $(which edl) --loader=/full/path/to/prog_ufs_firehose_8998_ddr.elf"
    rd() { $E r "$2" "$2.img" --memory=ufs --lun="$1"; }

## 2. Prepare the phone

1. Copy your data off the phone. Remove the screen lock and the Google account.
2. Settings > About phone: tap the build number seven times. In Developer options switch on
   **OEM unlocking** and **USB debugging**.
3. Write down the active slot:

       adb shell getprop ro.boot.slot_suffix

**The rest of this page assumes `_b`. If yours says `_a`, use `abl_a` wherever it says `abl_b`.**
Only ever write the slot that is active.

## 3. Enter EDL

    adb reboot edl
    lsusb | grep 05c6

`05c6:9008` is EDL. The screen stays black; that is normal. `05c6:900e` is a crash mode, not EDL: hold
Power for 20 seconds and try again.

To leave EDL, hold Power for 15 to 20 seconds. After our test the H1A1000 then started Android normally, from the
same slot.

**Now test the way in that works without Android.** Turn the phone off completely and unplug it. Hold Volume
Up and Volume Down together, and plug in the cable while you hold them. `lsusb` must show `05c6:9008`.
This worked the first time on our H1A1000 (28 December 2026). We have not tried it on an H1T1000.

If it does not work on your phone, a bootloader that does not start may leave you with no way back. We advise
you to stop there. Even when it works, we only know that it does with a healthy bootloader: we have
never had to rescue a phone with a broken one.

## 4. Test the connection, reading only

    $E printgpt --memory=ufs

It must list partitions such as `abl_a`, `abl_b` and `ftd`. If it stays at `Mode detected: sahara` or
repeats `Timed out`, press Ctrl+C, hold Power for 20 seconds, enter EDL again and use another port.
Do not go on until this works every time.

## 5. Back up

    for p in ssd persist misc keystore frp; do rd 0 $p; done
    rd 1 xbl_a; rd 2 xbl_b
    for p in abl_a abl_b boot_a boot_b modem_a modem_b tz_a tz_b hyp_a hyp_b \
             keymaster_a keymaster_b devinfo sec; do rd 4 $p; done
    for p in modemst1 modemst2 fsg fsc deviceinfo securefs ftd; do rd 5 $p; done

Also keep the system that is on the phone now. It is your only copy of it. These files are large (4 GB and 1 GB):

    rd 0 system_b; rd 0 vendor_b

Check the result:

    ls -l                                 # no file may be missing or 0 bytes
    mv ftd.img ftd-first.img && rd 5 ftd && cmp ftd-first.img ftd.img && echo "ftd is good"
    sudo chown "$USER" *.img && chmod 600 *.img
    sha256sum *.img > SHA256SUMS

`abl_*` must be 1048576 bytes and `ftd` 134217728 bytes. **Copy the folder to a second place before
you go on.** It holds your IMEI: keep it private.

## 6. Check the new bootloader file

*Skip steps 6 and 7 if fastboot already works on your phone.*

    ABL=/full/path/to/abl.img
    file "$ABL"                                       # ELF 32-bit, ARM
    [ "$(stat -c %s "$ABL")" -le 1048576 ] && echo "it fits"
    python3 /path/to/this/repository/tools/check-abl.py "$ABL" abl_b.img

`check-abl.py` looks for the "active code" text in both files. We could only try it on files without
that text, so treat its answer as a hint. If it finds the text in the new file, that file will
not help you.

## 7. Write it: one slot, one partition

*Only for phones that answer "Need active code".*

This is the dangerous step. Check that the line says `abl_b` (your active slot) and nothing else.

    $E w abl_b "$ABL" --memory=ufs --lun=4

**Do not leave EDL yet.** Read it back and compare:

    $E r abl_b abl_b-check.img --memory=ufs --lun=4
    cmp -n "$(stat -c %s "$ABL")" abl_b-check.img "$ABL" && echo "written correctly"

If it does not say "written correctly", put your own file back now, and read and compare again:

    $E w abl_b abl_b.img --memory=ufs --lun=4

Then restart the phone. Android should start as before, with your data:

    $E reset

## 8. Unlock

Go to the bootloader with `adb reboot bootloader`, or with Power and Volume Down. First only ask:

    fastboot devices
    fastboot getvar current-slot
    fastboot getvar unlocked
    fastboot flashing get_unlock_ability

If you get "Need active code" after the EDL flash, the new bootloader is not the one that is running: check
the slot. An ability of 0, or "Flashing Unlock is not allowed", means that OEM unlocking is off.

**The next command erases the phone.** Confirm on the phone if it asks.

    fastboot flashing unlock

Let Android start once. The first start takes several minutes. Then go back to the bootloader:

    fastboot flashing unlock_critical     # this may erase the phone again
    fastboot getvar unlocked              # must say: yes

From now on the phone shows a warning at every start.

## 9. Afterwards

- Make a second backup of `devinfo`, `deviceinfo`, `sec` and `abl_b`, under other names.
- Never run `fastboot flashing lock`.
- **After the EDL flash, do not switch slots yet.** Fastboot is part of the bootloader of the active slot. The
  other slot still has the old bootloader, which may refuse fastboot; you then cannot switch back without EDL.
- Do not put your old `abl_b.img` back. A forum user got the "active code" refusal back that way.

Installing Android 9 solves both: it puts one bootloader in both slots. In that one we found no
"active code" text, and on our phones, unlocked before, it accepts fastboot. We did not test whether it can unlock
a locked phone.

Next, also if you only want Android 15: **[install RED's Android 9](ANDROID9.md)**. If your phone already has
version `.118`, go to [../android15/docs/BUILDING.md](../android15/docs/BUILDING.md).

## If something goes wrong

| What you see | What to do |
|---|---|
| EDL command hangs | Ctrl+C, hold Power 20 s, enter EDL again, other port, `ModemManager` stopped |
| `No module named 'Cryptodome'` | harmless; `pip install pycryptodomex` |
| Phone does not start after step 7 | enter EDL with the buttons, write your own `abl_b.img` back, compare, `reset` |
| Phone starts in the other slot | the bootloader gave up on this one. `fastboot --set-active=b`. If fastboot refuses there, use EDL to write the working bootloader to that slot too, as in step 7 |
| Android keeps restarting after unlocking | in RED's recovery choose "Wipe data/factory reset" |
| No sign of life, no `9008` | charge it for an hour, try the buttons again with another cable. We know no other way |

Asking for help? Never post your backup files, serial number or IMEI.
