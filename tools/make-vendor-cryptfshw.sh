#!/bin/bash
# Build a test vendor image = known-good vendor + self-contained cryptfshw QSEE HAL
# (device/red/hydrogenone/cryptfshw).
# Works on a COPY via debugfs (no root, no mounting). Never touches the source image.
#
# The HAL is labelled with the stock keymaster's SELinux types, so the stock
# precompiled vendor policy needs no changes:
#   binary  -> hal_keymaster_qti_exec  (runs in hal_keymaster_qti: already has /dev/qseecom)
#   service -> hal_keymaster_hwservice (already in known-good vendor_hwservice_contexts;
#                                       vold is a keymaster client so it may "find" it)
set -euo pipefail

ANDROID=${ANDROID:?set ANDROID to the root of the Android source tree}
O=$ANDROID/out/target/product/hydrogenone
SRC=$ANDROID/hydrogenone/known-good-vendor-raw.img
IMG=$ANDROID/hydrogenone/keymaster-patch/vendor-cryptfshw.raw.img
SPARSE=$ANDROID/hydrogenone/keymaster-patch/vendor-cryptfshw.img
WORK=$(mktemp -d)

BIN_NAME=vendor.qti.hardware.cryptfshw@1.0-service-qti.qsee.hydrogenone
LIB_NAME=vendor.qti.hardware.cryptfshw@1.0.so
RC_NAME=vendor.qti.hardware.cryptfshw@1.0-service-qti.qsee.hydrogenone.rc
BIN=$O/vendor/bin/hw/$BIN_NAME
LIB64=$O/vendor/lib64/$LIB_NAME
RC=$O/vendor/etc/init/$RC_NAME
for f in "$SRC" "$BIN" "$RC"; do [ -f "$f" ] || { echo "missing: $f"; exit 1; }; done

# Refuse to proceed if the HAL already exists in the source image.
if debugfs -R "stat /bin/hw/$BIN_NAME" "$SRC" 2>/dev/null | grep -q Inode; then
  echo "source image already contains $BIN_NAME"; exit 1; fi

cp --reflink=auto "$SRC" "$IMG"

label() { printf '%s\0' "$1" > "$WORK/label-$2"; echo "$WORK/label-$2"; }
L_EXEC=$(label u:object_r:hal_keymaster_qti_exec:s0 exec)
L_LIB=$(label u:object_r:vendor_file:s0 lib)
L_CFG=$(label u:object_r:vendor_configs_file:s0 cfg)
T=0x495b9700   # stock timestamp: 2008-12-31 11:00 -0500

# Edited copies of manifest.xml and vendor_file_contexts
debugfs -R 'cat /etc/vintf/manifest.xml' "$IMG" 2>/dev/null > "$WORK/manifest.orig"
debugfs -R 'cat /etc/selinux/vendor_file_contexts' "$IMG" 2>/dev/null > "$WORK/fc.orig"
grep -q cryptfshw "$WORK/manifest.orig" && { echo "manifest already has cryptfshw"; exit 1; }
python3 -I - "$WORK/manifest.orig" "$WORK/manifest.xml" <<'PY'
import sys
s = open(sys.argv[1]).read()
hal = '''    <hal format="hidl">
        <name>vendor.qti.hardware.cryptfshw</name>
        <transport>hwbinder</transport>
        <version>1.0</version>
        <interface>
            <name>ICryptfsHw</name>
            <instance>default</instance>
        </interface>
        <fqname>@1.0::ICryptfsHw/default</fqname>
    </hal>
'''
i = s.rindex('    <sepolicy>')
open(sys.argv[2], 'w').write(s[:i] + hal + s[i:])
PY
cp "$WORK/fc.orig" "$WORK/vendor_file_contexts"
printf '/(vendor|system/vendor)/bin/hw/vendor\\.qti\\.hardware\\.cryptfshw@1\\.0-service-qti\\.qsee\\.hydrogenone\t\tu:object_r:hal_keymaster_qti_exec:s0\n' >> "$WORK/vendor_file_contexts"

# path-in-image  host-file  mode  uid  gid  labelfile
add() {
  local p=$1 h=$2 m=$3 u=$4 g=$5 l=$6 d b
  d=$(dirname "$p"); b=$(basename "$p")
  cat <<EOF
cd $d
write $h $b
cd /
sif $p mode 0$(printf '%o' $((0100000 | 0$m)))
sif $p uid $u
sif $p gid $g
sif $p atime $T
sif $p mtime $T
sif $p ctime $T
sif $p crtime $T
ea_set -f $l $p security.selinux
EOF
}
{
  add /bin/hw/$BIN_NAME "$BIN" 755 0 2000 "$L_EXEC"
  add /etc/init/$RC_NAME "$RC" 644 0 0 "$L_CFG"
  echo "rm /etc/vintf/manifest.xml"
  add /etc/vintf/manifest.xml "$WORK/manifest.xml" 644 0 0 "$L_CFG"
  echo "rm /etc/selinux/vendor_file_contexts"
  add /etc/selinux/vendor_file_contexts "$WORK/vendor_file_contexts" 644 0 0 "$L_CFG"
} > "$WORK/cmds"

debugfs -w -f "$WORK/cmds" "$IMG" > "$WORK/debugfs.log" 2>&1
if grep -iE 'error|not found|cannot|failed' "$WORK/debugfs.log" | grep -v '^debugfs 1'; then
  echo "debugfs reported problems; see $WORK/debugfs.log"; exit 1; fi

echo "=== e2fsck ==="
e2fsck -fn "$IMG"

echo "=== verify added/changed files ==="
for p in /bin/hw/$BIN_NAME /etc/init/$RC_NAME /etc/vintf/manifest.xml /etc/selinux/vendor_file_contexts; do
  printf '%s\n  ' "$p"
  debugfs -R "stat $p" "$IMG" 2>/dev/null | grep -E '^Inode|^User' | tr '\n' ' '; echo
  printf '  '; debugfs -R "ea_list $p" "$IMG" 2>/dev/null | grep selinux
done
cmp <(debugfs -R "cat /bin/hw/$BIN_NAME" "$IMG" 2>/dev/null) "$BIN" && echo "binary content OK"
echo "=== manifest diff ==="
diff "$WORK/manifest.orig" <(debugfs -R 'cat /etc/vintf/manifest.xml' "$IMG" 2>/dev/null) || true
echo "=== file_contexts diff ==="
diff "$WORK/fc.orig" <(debugfs -R 'cat /etc/selinux/vendor_file_contexts' "$IMG" 2>/dev/null) || true

img2simg "$IMG" "$SPARSE"
simg2img "$SPARSE" "$WORK/roundtrip.raw"
cmp "$WORK/roundtrip.raw" "$IMG" && echo "sparse round-trip OK"
rm -f "$WORK/roundtrip.raw"
ls -lh "$IMG" "$SPARSE"
echo "workdir: $WORK"
