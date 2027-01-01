#!/bin/bash
# Copy the device tree into a LineageOS 22.2 source tree and apply the patches.
# Everything is checked first; nothing is changed if one patch does not fit.
set -euo pipefail
[ $# = 1 ] && [ -f "$1/build/envsetup.sh" ] || { echo "usage: $0 /path/to/android15"; exit 1; }
H=$(cd "$(dirname "$0")" && pwd); T=$(cd "$1" && pwd)
[ ! -e "$T/device/red/hydrogenone" ] || { echo "device/red/hydrogenone already exists; move it away first"; exit 1; }
while read -r p f; do
  git -C "$T/$p" apply --check "$H/patches/$f" || { echo "does not fit: $p (made on $(grep "^$p " "$H/patches/BASES.txt" | cut -d' ' -f2))"; exit 1; }
done < "$H/patches/series"
while read -r p f; do git -C "$T/$p" apply --whitespace=nowarn "$H/patches/$f"; echo "patched $p"; done < "$H/patches/series"
mkdir -p "$T/device/red"; cp -r "$H/device/red/hydrogenone" "$T/device/red/"
[ -n "${H1_SETUP:-}" ] || echo "Done. Next: docs/PROPRIETARY-FILES.md"
