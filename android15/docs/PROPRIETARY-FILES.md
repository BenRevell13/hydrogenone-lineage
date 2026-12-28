# Files that are not here

RED's, Leia's, Qualcomm's and Google's files are not ours to share. You take them from **your own
phone**. `tools/prepare-stock.py` finds, checks and adapts most of them.

## 1. Android 9 images

You need raw copies of RED's Android 9 `system`, `vendor` and `boot`. **Android 8.1 files do not work**, so
an EDL backup made before the upgrade is no use here. Take them from the package that you installed
in [../../docs/ANDROID9.md](../../docs/ANDROID9.md):

    mkdir STOCK
    simg2img /path/to/package/system.img STOCK/system.img
    simg2img /path/to/package/vendor.img STOCK/vendor.img
    cp /path/to/package/boot.img STOCK/

The tools are tested with RED's build **`H1A1000.082ho.01.00.10r.118`** (Settings > About phone, or
`adb shell getprop ro.build.display.id`). They compare checksums, so another version is reported
instead of being used.

## 2. Apps that are not in Android 9

| File | Where it comes from |
|---|---|
| `CloudMindsCamera.apk` 3.9.10 | RED's later camera update. If your phone has it: `adb shell pm path com.cloudminds.camera`, then `adb pull` that file. The stock system has 3.4.10, which we did not try |
| `MPV3D.apk` | the [author's release of 2022-10-30](https://github.com/jakedowns/mpv-android/releases/tag/mpv-3d-2022-10-30) |

Put them in one folder. To build without one, see "Leaving things out".

## 3. Run the tools

After `apply.sh` and after building the kernel:

    android15/tools/prepare-stock.py STOCK ANDROID EXTRA
    cd ANDROID/device/red/hydrogenone && ./extract-files.py STOCK/unpacked

`prepare-stock.py` unpacks the images and

- corrects `libdiag`, `libtime_genoff` and `libGPreqcancel_svc`, which otherwise let `qseecomd` be killed
  shortly after startup and freeze the phone
- copies the files that are used unchanged
- adapts the launcher, the file manager's library, the Leia library and the boot animation
- joins the kernel and the phone's device tree, with RED's built-in `fstab` switched off (it lists only
  `/vendor`, and Android 15 would not mount `/system`)
- copies the power-menu pictures

At the end it lists what is still missing. `extract-files.py` then copies the 659 vendor files and
makes the other changes.

## 4. The calling app (VoLTE)

This needs two small parts of an Android 11 tree (LineageOS 18.1), built there with
`m ims-ext-common android.hidl.manager-V1.0-java`. In that tree:

    S=out/soong/.intermediates
    python3 REPO/tools/ims/make_ims.py STOCK/unpacked/system/system/priv-app/ims/ims.apk \
      $S/vendor/codeaurora/telephony/ims/ims-ext-common/ims-ext-common/android_common/dex/ims-ext-common.jar \
      $S/system/libhidl/transport/manager/1.0/android.hidl.manager-V1.0-java/android_common/dex/android.hidl.manager-V1.0-java.jar \
      /tmp/ims-a11.apk

Then in the Android 15 tree:

    source build/envsetup.sh && lunch lineage_hydrogenone-bp1a-user
    m zipalign
    device/red/hydrogenone/prebuilt/ims/build.sh /tmp/ims-a11.apk

The build signs the result with your own platform key.

## 5. Four background pictures

Our carbon texture is not included. Any dark picture does; the names must be the same:

    cd ANDROID
    magick -size 1440x2560 gradient:'#242424-#0c0c0c' /tmp/dark.jpg
    for d in frameworks/base/packages/SystemUI packages/apps/Settings packages/apps/LineageParts; do
      mkdir -p $d/res/drawable-nodpi && cp /tmp/dark.jpg $d/res/drawable-nodpi/hydrogen_carbon.jpg
    done
    magick /tmp/dark.jpg -resize '1440x900!' \
      packages/inputmethods/LatinIME/java/res/drawable-nodpi/hydrogen_keyboard_carbon.jpg

## Leaving things out

Remove the name from the list in the device tree:

| Name | File | What you lose |
|---|---|---|
| `RedCameraLab` | `device.mk` (and its part in `redcamera/Android.mk`) | nothing: it is our own changed copy of RED's camera and is not published |
| `CloudMindsCamera` | `device.mk` | RED's camera, and with it 3D photos and video |
| `ImsHydrogenOne` | `device.mk` | VoLTE. **On a carrier without 2G or 3G you then cannot call at all** |
| `MPV3D`, `Photos`, `CloudmindsLauncher` | `branding.mk` | that app |

We only build with everything in place, so leaving things out is untested.

## Lists

- `missing-files.sha256`: every file left out of the device tree. `CloudmindsLauncher.apk`,
  `bootanimation.zip`, `com.leia.android.lights.jar`, `ims-hydrogenone.apk` and the kernel get another
  checksum when you make them, because packing and signing differ.
- `missing-artwork.txt`: pictures left out of the patches.
- `device/red/hydrogenone/proprietary-files.txt`: files from RED's vendor partition.
