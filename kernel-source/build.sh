#!/bin/bash
# build.sh KERNEL STOCK_CONFIG ANDROID OUT: build Image.gz with the Android 11 clang.
# KERNEL: patched kernel source. STOCK_CONFIG: the phone's own /proc/config.gz, unpacked.
# ANDROID: LineageOS 18.1 source (for its compilers). OUT: output folder.
set -euo pipefail
[ $# = 4 ] || { sed -n 2,4p "$0"; exit 1; }
H=$(cd "$(dirname "$0")" && pwd); SRC=$(realpath "$1"); CFG=$(realpath "$2"); A=$(realpath "$3")/prebuilts
mkdir -p "$4"; O=$(realpath "$4")
export PATH=$A/clang/host/linux-x86/clang-r383902b1/bin:$A/gcc/linux-x86/aarch64/aarch64-linux-android-4.9/bin:$A/gcc/linux-x86/arm/arm-linux-androideabi-4.9/bin:/usr/bin:/bin
export KBUILD_BUILD_USER=hydrogenone KBUILD_BUILD_HOST=lineage
k() { make -C "$SRC" O="$O" ARCH=arm64 CC=clang CLANG_TRIPLE=aarch64-linux-gnu- CROSS_COMPILE=aarch64-linux-android- CROSS_COMPILE_ARM32=arm-linux-androideabi- HOSTCFLAGS="-Wall -O2 -fomit-frame-pointer -std=gnu89 -fcommon -Wno-error" KCFLAGS=-Wno-error -j"$(nproc)" "$@"; }
cat "$CFG" "$H/red.fragment" > "$O/.config"
k olddefconfig
k Image.gz
