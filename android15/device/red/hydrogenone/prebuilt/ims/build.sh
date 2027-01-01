#!/bin/bash
# build.sh ims-a11.apk: add the SubscriptionController stand-in to RED's IMS app (already patched for
# Android 11) and sign it with the platform key. Run from the top of the Android 15 tree.
set -e; I=device/red/hydrogenone/prebuilt/ims; J=prebuilts/jdk/jdk21/linux-x86/bin; W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
mkdir -p $W/stub/android/telephony $W/c
echo 'package android.telephony; public class SubscriptionManager { public static int getSubscriptionId(int slot) { return 0; } }' > $W/stub/android/telephony/SubscriptionManager.java
$J/javac --release 17 -d $W/c -sourcepath $W/stub $I/shim/com/android/internal/telephony/SubscriptionController.java
$J/java -cp prebuilts/r8/r8.jar com.android.tools.r8.D8 --min-api 28 --output $W $W/c/com/android/internal/telephony/SubscriptionController.class
mv $W/classes.dex $W/classes4.dex; cp "$1" $W/u.apk; ! unzip -l $W/u.apk | grep -q classes4.dex; zip -qd $W/u.apk 'META-INF/*' > /dev/null 2>&1 || true; python3 -I $I/patch.py $W/u.apk $W/classes.dex; (cd $W && zip -q u.apk classes.dex classes4.dex)
prebuilts/build-tools/linux-x86/bin/zipalign -f 4 $W/u.apk $W/a.apk
$J/java -jar prebuilts/sdk/tools/linux/lib/apksigner.jar sign --min-sdk-version 28 --key build/make/target/product/security/platform.pk8 --cert build/make/target/product/security/platform.x509.pem --out $I/ims-hydrogenone.apk $W/a.apk
rm -f $I/ims-hydrogenone.apk.idsig
