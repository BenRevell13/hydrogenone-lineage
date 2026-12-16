#!/bin/bash
# Replace one file inside an ext4 image (e.g. a raw vendor image) using debugfs,
# without root or mounting. Keeps the original file's mode, uid, gid, SELinux
# label and timestamps. Usage:
#   img-replace-file.sh IMAGE /path/in/image NEW_HOST_FILE
set -euo pipefail
IMG=$1 P=$2 NEW=$3
[ -f "$IMG" ] && [ -f "$NEW" ] || { echo "usage: $0 IMAGE /path/in/image NEWFILE"; exit 1; }

STAT=$(debugfs -R "stat $P" "$IMG" 2>/dev/null)
echo "$STAT" | grep -q '^Inode:' || { echo "not found in image: $P"; exit 1; }
MODE=$(echo "$STAT" | sed -n 's/.*Mode: *\([0-7]*\).*/\1/p' | head -1)
UID_=$(echo "$STAT" | sed -n 's/^User: *\([0-9]*\).*/\1/p' | head -1)
GID_=$(echo "$STAT" | sed -n 's/.*Group: *\([0-9]*\).*/\1/p' | head -1)
MTIME=$(echo "$STAT" | sed -n 's/^ *mtime: *\(0x[0-9a-f]*\).*/\1/p' | head -1)
# debugfs prints the trailing NUL as the text \000; strip it so the label is stored exactly once-terminated.
LABEL=$(debugfs -R "ea_get $P security.selinux" "$IMG" 2>/dev/null | tr -d '\0' | grep -o 'u:object_r:[^ "]*' | head -1 | sed 's/\\000.*$//')
[ -n "$MODE" ] && [ -n "$UID_" ] && [ -n "$GID_" ] && [ -n "$LABEL" ] || { echo "could not read attributes of $P"; exit 1; }

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
printf '%s\0' "$LABEL" > "$W/label"
D=$(dirname "$P"); B=$(basename "$P")
cat > "$W/cmds" <<EOF
rm $P
cd $D
write $NEW $B
cd /
sif $P mode 0$(printf '%o' $((0100000 | 0$MODE)))
sif $P uid $UID_
sif $P gid $GID_
sif $P atime ${MTIME:-0x495b9700}
sif $P mtime ${MTIME:-0x495b9700}
sif $P ctime ${MTIME:-0x495b9700}
sif $P crtime ${MTIME:-0x495b9700}
ea_set -f $W/label $P security.selinux
EOF
OUT=$(debugfs -w -f "$W/cmds" "$IMG" 2>&1)
if echo "$OUT" | grep -iE 'error|not found|cannot|failed' | grep -v '^debugfs 1'; then
  echo "debugfs reported problems for $P"; exit 1; fi
cmp -s <(debugfs -R "cat $P" "$IMG" 2>/dev/null) "$NEW" || { echo "content mismatch after write: $P"; exit 1; }
NEWLEN=$(debugfs -R "ea_list $P" "$IMG" 2>/dev/null | sed -n 's/.*security.selinux (\([0-9]*\)).*/\1/p')
[ "$NEWLEN" = $(( ${#LABEL} + 1 )) ] || { echo "label length wrong on $P: $NEWLEN"; exit 1; }
echo "replaced $P (mode $MODE uid $UID_ gid $GID_ $LABEL, xattr $NEWLEN bytes)"
