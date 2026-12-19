#!/bin/bash
# pack.sh OUT STOCK_BOOT DTB_DIR ANDROID NEW_BOOT: make a boot image with the stock ramdisk,
# command line, version and patch date, signed with the public AOSP test key.
# OUT: build.sh's output folder. STOCK_BOOT: boot image to copy the ramdisk from.
# DTB_DIR: the device trees from the end of the stock kernel, named dtb00.dtb, dtb01.dtb ...
# ANDROID: LineageOS 18.1 source, already built once (for boot_signer).
set -euo pipefail
[ $# = 5 ] || { sed -n 2,6p "$0"; exit 1; }
O=$1; L=$2; DT=$3; A=$4; N=$5; W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
P=$A/build/make/target/product/security; BS=$A/out/host/linux-x86/bin/boot_signer
# The bootloader puts the device tree at base + 0x3200000. A bigger kernel does not start.
python3 -I - "$O/arch/arm64/boot/Image" <<'P'
import struct, sys
size = struct.unpack_from('<Q', open(sys.argv[1], 'rb').read(64), 16)[0]
print('kernel in memory: %.1f MB, limit 51.9 MB' % (size / 1e6))
sys.exit('TOO BIG for the bootloader' if size > 0x3180000 else 0)
P
CMD=$(unpack_bootimg --boot_img "$L" --out "$W/l" | sed -n 's/^command line args: //p')
cat "$O/arch/arm64/boot/Image.gz" "$DT"/dtb[0-9]*.dtb > "$W/k"
mkbootimg --kernel "$W/k" --ramdisk "$W/l/ramdisk" --cmdline "$CMD" --base 0 --kernel_offset 0x8000 --ramdisk_offset 0x1000000 --second_offset 0xf00000 --tags_offset 0x100 --pagesize 4096 --header_version 1 --os_version 9 --os_patch_level 2019-04-05 -o "$W/b.img"
"$BS" /boot "$W/b.img" "$P/verity.pk8" "$P/verity.x509.pem" "$N"
"$BS" -verify "$N"
sha256sum "$N"
