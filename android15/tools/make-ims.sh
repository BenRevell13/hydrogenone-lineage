#!/bin/bash
# make-ims.sh ANDROID STOCK: make the calling app (VoLTE) from RED's own ims.apk.
#   ANDROID  the Android 15 source, after apply.sh
#   STOCK    the folder that prepare-stock.py used (it must contain "unpacked")
# Everything else comes from the Android 15 source, apart from one small LineageOS library that is
# downloaded. No Android 11 source is needed. The build signs the app with your own platform key.
set -euo pipefail
[ $# = 2 ] && [ -d "$1/device/red/hydrogenone/prebuilt/ims" ] || { sed -n '2,6s/^# \{0,1\}//p' "$0"; exit 1; }
here=$(cd "$(dirname "$0")/../.." && pwd); android=$(cd "$1" && pwd); stock=$(cd "$2" && pwd)
ims=$stock/unpacked/system/system/priv-app/ims/ims.apk
[ -f "$ims" ] || ims=$stock/unpacked/system/priv-app/ims/ims.apk
[ -f "$ims" ] || { echo "RED's ims.apk is not in $stock/unpacked. Run prepare-stock.py first."; exit 1; }
commit=aa73e97ce334422309585057987787a5125ada58     # lineage-18.1
java=$android/prebuilts/jdk/jdk21/linux-x86/bin; bin=$android/prebuilts/build-tools/linux-x86/bin
api=$android/prebuilts/sdk/30/system/android.jar
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT; cd "$work"

git init -q telephony
git -C telephony fetch -q --depth 1 \
  "${IMS_LIBRARY:-https://github.com/LineageOS/android_vendor_codeaurora_telephony}" "$commit"
git -C telephony checkout -q "$commit"
src=telephony/ims/ims-ext-common/src

jar() {  # jar NAME JAVA-FILES...: compile for Android 9 and newer
  local name=$1; shift; mkdir -p "$name"
  "$java/javac" -nowarn --release 8 -cp "$api" -d "$name" "$@" 2> "$name.log" || { cat "$name.log"; exit 1; }
  find "$name" -name '*.class' > "$name.txt"
  "$java/java" -cp "$android/prebuilts/r8/r8.jar" com.android.tools.r8.D8 --min-api 28 --lib "$api" \
    --output "$name.jar" "@$name.txt"
}

mkdir aidl
while read -r f; do
  "$bin/aidl" --lang=java -I"$src" -I"$android/frameworks/native/aidl/gui" \
    -I"$android/frameworks/base/core/java" -o aidl "$f"
done < <(grep -rl --include='*.aidl' interface "$src/org")
for p in manager base; do
  "$bin/hidl-gen" -o hidl -Ljava -randroid.hidl:"$android/system/libhidl/transport" "android.hidl.$p@1.0"
done
find "$src/org" aidl -name '*.java' > ext-sources.txt; jar ext @ext-sources.txt
find hidl -name '*.java' > hidl-sources.txt; jar manager @hidl-sources.txt

python3 -I "$here/tools/ims/make_ims.py" "$ims" ext.jar manager.jar ims.apk
cd "$android" && bash device/red/hydrogenone/prebuilt/ims/build.sh "$work/ims.apk"
echo "made device/red/hydrogenone/prebuilt/ims/ims-hydrogenone.apk"
