# Building Android 15

These steps were written from our own setup. Nobody has followed them from scratch on a
clean computer yet, so expect gaps.

1. Get the LineageOS 22.2 source (`repo init -u https://github.com/LineageOS/android.git
   -b lineage-22.2 --git-lfs`, then `repo sync`). Also clone
   `LineageOS/android_hardware_sony_timekeep` (branch `lineage-22.2`) to
   `hardware/sony/timekeep`.
2. From this folder: `./apply.sh /path/to/android15`
3. Kernel: clone `LineageOS/android_kernel_essential_msm8998` to `kernel/red/msm8998` at
   the commit in `kernel-source/README.md` and apply the patch there.
4. Add the missing files; see [PROPRIETARY-FILES.md](PROPRIETARY-FILES.md).
5. Optional: MindTheGapps, branch `vic`, in `vendor/gapps`.
6. Build:

       source build/envsetup.sh
       lunch lineage_hydrogenone-bp1a-user
       m bootimage vendorimage systemimage

7. Sign the boot image as `/boot` with AOSP's public verity key
   (`build/target/product/security/verity.pk8` and `verity.x509.pem`, `boot_signer` from an
   Android 11 tree). RED's bootloader rejects an unsigned one.

Use your own release keys for anything you use daily. Without them the build uses
public test keys, and changing keys later means erasing the phone. Never publish them.

## Memory

With 31 GB of RAM the planning step needs up to 22 GB. We build with `-j4` and use
`patches/build_blueprint.patch`, which limits that step's memory. It is only for the
computer and can be left out. The first full build took hours; small changes take 5 to
20 minutes.

## Installing

We install to slot B and keep RED's Android 9 in slot A. Coming from Android 9 or 11 the
phone must be erased, because the storage encryption is different. Erase `userdata` and
let the first start format it: a 256 GB H1T1000 then shows all its space. Never flash a
ready-made userdata image, and never touch `ftd`.

If it does not start: hold Power and Volume Down for the bootloader. The bootloader counts
failed starts, so set slot B active again before retrying.
