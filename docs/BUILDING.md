# Building

Read [WARNINGS.md](WARNINGS.md) first. How to unlock the phone: [UNLOCKING.md](UNLOCKING.md).
The phone needs RED's Android 9; most still have 8.1: [ANDROID9.md](ANDROID9.md).

1. Get the LineageOS 18.1 source (`repo init -u https://github.com/LineageOS/android.git -b lineage-18.1`,
   then `repo sync`). In `external/chromium-webview/prebuilt/arm64` and `arm`, run
   `git lfs pull github`. Without it, webview.apk is only a small text file.
2. From this repository: `./apply.sh /path/to/android`
3. Add the files listed in `docs/missing-files.sha256`; see PROPRIETARY-FILES.md.
4. Optional: MindTheGapps (Android 11, `rho`) in `vendor/gapps`.
5. Build:

       source build/envsetup.sh
       lunch lineage_hydrogenone-userdebug
       export TARGET_KERNEL_CONFIG=msmcortex_defconfig TARGET_FORCE_PREBUILT_KERNEL=true
       m systemimage

   The build system also expects a kernel tree in `kernel/red/hydrogenone` for its
   headers. We use Google's 4.4 msm kernel there; the boot image is made separately,
   from RED's binary or from `kernel-source/`.

The system image is protected by dm-verity, so rebuild it instead of editing it.

These steps were written from our own setup. Nobody has yet followed them from
scratch on a clean computer, so expect gaps and please report them.
