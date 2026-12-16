#!/bin/bash
# usage: build.sh out.apk (run from the Android tree root after building ims-ext-common and android.hidl.manager-V1.0-java)
set -e; W=${IMS_DIR:-hydrogenone/work/ims}; S=out/soong/.intermediates
python3 $W/make_ims.py $W/stock/ims/ims.apk $S/vendor/codeaurora/telephony/ims/ims-ext-common/ims-ext-common/android_common/dex/ims-ext-common.jar $S/system/libhidl/transport/manager/1.0/android.hidl.manager-V1.0-java/android_common/dex/android.hidl.manager-V1.0-java.jar $W/u.apk
out/soong/host/linux-x86/bin/zipalign -f 4 $W/u.apk $W/a.apk
prebuilts/jdk/jdk11/linux-x86/bin/java -Djava.library.path=out/soong/host/linux-x86/lib64:prebuilts/sdk/tools/linux/lib64 -jar prebuilts/sdk/tools/linux/lib/apksigner.jar sign --min-sdk-version 28 --key build/make/target/product/security/platform.pk8 --cert build/make/target/product/security/platform.x509.pem --out "$1" $W/a.apk
rm -f $W/u.apk $W/a.apk
