# Building Android 15

**New to this? Follow [START-TO-FINISH.md](START-TO-FINISH.md) instead.** Its script runs the steps below for you.
This page is for people who want to do or change them by hand.

**Nobody has followed this from beginning to end on a clean computer yet.** On 28 December 2026 we ran the
preparation tools on RED's untouched Android 9 images and got the same files that our own
phones use, but the source download and the full build from this repository were not repeated.
Expect to solve a problem or two, and please open an issue about it.

The phone needs RED's Android 9 before any of this is useful; most still have 8.1. See
[../../docs/ANDROID9.md](../../docs/ANDROID9.md).

You need: Linux, about 400 GB of free disk space, 32 GB of memory, and the usual LineageOS build
packages, plus `e2fsprogs`, `apktool`, `openssl`, `git-lfs` and ImageMagick.

`A15` is your Android 15 source folder, `REPO` is this repository.

## 1. Download the source

    mkdir -p "$A15" && cd "$A15"
    repo init -u https://github.com/LineageOS/android.git -b lineage-22.2 --git-lfs
    repo sync -c -j4
    git clone -b lineage-22.2 https://github.com/LineageOS/android_hardware_sony_timekeep \
      hardware/sony/timekeep

Google apps are optional: MindTheGapps, branch `vic`, in `vendor/gapps`.

## 2. Add this port

    "$REPO/android15/apply.sh" "$A15"

It checks everything first. With the newest source, as above, a patch may no longer fit.
`patches/BASES.txt` then has the commit that it was made on; check that project out at that commit and
start again. `manifest.xml` lists the exact versions of all projects that we built with; `setup.sh` uses those.

## 3. Build the kernel

    git clone -b lineage-22.2 https://github.com/LineageOS/android_kernel_essential_msm8998 \
      kernel/red/msm8998
    cd kernel/red/msm8998
    git checkout 6b8b478e9aacc68f020d3869dfaf4168c7306876
    git apply "$REPO/android15/kernel-source/hydrogenone-4.4.302.patch"

We used clang r383902b1, which is in the Android 11 tools
(`platform/prebuilts/clang/host/linux-x86`, tag `android-11.0.0_r46`). GCC 4.9 comes with the Android 15
source.

    export PATH=/path/to/clang-r383902b1/bin:$A15/prebuilts/gcc/linux-x86/aarch64/aarch64-linux-android-4.9/bin:$A15/prebuilts/gcc/linux-x86/arm/arm-linux-androideabi-4.9/bin:$PATH
    M="make O=out ARCH=arm64 CC=clang CLANG_TRIPLE=aarch64-linux-gnu- CROSS_COMPILE=aarch64-linux-android- CROSS_COMPILE_ARM32=arm-linux-androideabi- KCFLAGS=-Wno-error"
    export KBUILD_BUILD_USER=hydrogenone KBUILD_BUILD_HOST=lineage   # otherwise your own names go into the kernel
    $M lineageos_hydrogenone_defconfig
    $M HOSTCFLAGS="-Wall -O2 -fomit-frame-pointer -std=gnu89 -fcommon -Wno-error" -j8 Image.gz

## 4. Add RED's files

They come from RED's Android 9 package; see [PROPRIETARY-FILES.md](PROPRIETARY-FILES.md). In short, with
`system.img`, `vendor.img` and `boot.img` of Android 9 in the folder `STOCK`:

    "$REPO/android15/tools/prepare-stock.py" "$STOCK" "$A15" /path/to/extra/apps
    cd "$A15/device/red/hydrogenone" && ./extract-files.py "$STOCK/unpacked"

## 5. Make your keys

See [SIGNING-KEYS.md](SIGNING-KEYS.md). Do this **before** the first build.

## 6. Build

    cd "$A15"
    source build/envsetup.sh
    export GOGC=40 GOMEMLIMIT=15GiB NINJA_HIGHMEM_NUM_JOBS=1     # with 32 GB of memory
    export BUILD_USERNAME=hydrogenone BUILD_HOSTNAME=lineage     # otherwise your own names go into the system
    lunch lineage_hydrogenone-bp1a-user
    m -j4 bootimage vendorimage systemimage

Use `userdebug` in place of `user` while you are still looking for problems: `user` has no root access
over USB.

With 31 GB of memory the planning step needs up to 22 GB. We build with `-j4` and with
`patches/build_blueprint.patch`, which limits that step; it only concerns the computer and can be
left out. The first build takes hours, small changes 5 to 20 minutes.

## 7. Sign the boot image

RED's bootloader rejects an unsigned one. The key is a public one from Android 11:


    VERITY_KEYS=~/android11-verity-keys # or whereever else the keys should live
    VERITY_URL=https://raw.githubusercontent.com/LineageOS/android_build/lineage-18.1/target/product/security
    curl -fsSLOO $VERITY_URL/verity.{pk8,x509.pem} --output-dir $VERITY_KEYS --create-dirs
    P=out/target/product/hydrogenone
    "$REPO/android15/tools/sign-boot.py" $P/boot.img $VERITY_KEYS boot-signed.img

This is a public key, so it only satisfies the bootloader. It does not protect anything.

Next: [INSTALLING.md](INSTALLING.md).
