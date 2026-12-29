# Kernel for Android 15 (4.4.302)

`hydrogenone-4.4.302.patch` applies to
[LineageOS/android_kernel_essential_msm8998](https://github.com/LineageOS/android_kernel_essential_msm8998),
branch `lineage-22.2`, commit `6b8b478e9aacc68f020d3869dfaf4168c7306876`. Licence: GPL v2.

    make ARCH=arm64 O=out lineageos_hydrogenone_defconfig
    make ARCH=arm64 O=out Image.gz

We build it with clang r383902b1 and GCC 4.9 from the Android 11 prebuilts. The kernel may
use at most 51.9 MB in memory. Append the phone's device tree; see
[../docs/PROPRIETARY-FILES.md](../docs/PROPRIETARY-FILES.md).

It has the Hydrogen One drivers of the [Android 11 kernel](../../kernel-source/README.md)
(where they came from is listed there), and:

- the options that Android 15 needs, with `xt_owner` and eBPF in place of `xt_qtaguid`
- `ion`: cache operations without a user mapping. Without this RED's JPEG code read old
  memory, and about 5 of 8 photos were damaged. The Android 11 kernel has the same code.
- `leds-qpnp`: keeps the pauses of a blinking light, which otherwise flashed about 4 times
  a second
- `qcacld`: the hotspot session restarts when Android changes its MAC address. Without this the
  hotspot looks on, but no device can see it
- `qcacld`: log lines that say why a Wi-Fi link was lost
