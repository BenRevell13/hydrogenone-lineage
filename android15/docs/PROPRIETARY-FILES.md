# Files that are not here

RED's, Leia's, Qualcomm's and Google's files are not ours to share. You take them from **your own
phone**. `tools/prepare-stock.py` finds, checks and adapts most of them. `setup.sh files` does all of this page
for you; see [START-TO-FINISH.md](START-TO-FINISH.md).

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

At the end it lists what is still missing. `extract-files.py` then copies the 664 vendor files and
makes the other changes.

## 4. The calling app (VoLTE)

After `prepare-stock.py`, one script makes it from RED's own `ims.apk`:

    android15/tools/make-ims.sh ANDROID STOCK

It needs two small libraries from Android 11. The script compiles both with the tools in the Android 15
source: one from a small LineageOS repository that it downloads, one from the Android 15 source itself. The
build signs the app with your own platform key.

**Not yet tried on a phone.** The app on our phones has the same two libraries from a full Android 11 build.
We compared the two: the same classes and methods, apart from small differences that a newer compiler makes.
To do it our way, run `m ims-ext-common android.hidl.manager-V1.0-java` in a LineageOS 18.1 tree, give the
two jars to `tools/ims/make_ims.py`, and its result to `device/red/hydrogenone/prebuilt/ims/build.sh`.

## 5. Four background pictures

The carbon texture of the menus, settings and keyboard is a part of RED's wallpaper, so it is not included.
`tools/prepare-stock.py` has put the wallpaper in the device tree; this makes the pictures from it:

    cd ANDROID
    magick device/red/hydrogenone/branding/overlay/frameworks/base/core/res/res/drawable-560dpi/default_wallpaper.jpg \
      -resize x3850 -crop 1440x3850+0+0 +repage -roll +0-2415 -crop 1440x2560+0+0 +repage -quality 92 /tmp/carbon.jpg
    for d in frameworks/base/packages/SystemUI packages/apps/Settings packages/apps/LineageParts; do
      mkdir -p $d/res/drawable-nodpi && cp /tmp/carbon.jpg $d/res/drawable-nodpi/hydrogen_carbon.jpg
    done
    mkdir -p packages/inputmethods/LatinIME/java/res/drawable-nodpi
    magick /tmp/carbon.jpg -crop 1440x900+0+0 +repage -quality 90 \
      packages/inputmethods/LatinIME/java/res/drawable-nodpi/hydrogen_keyboard_carbon.jpg

Any other dark pictures with these names and sizes work too.

## Leaving things out

The build leaves out the first three by itself when their APK is not there. For the others, remove
the name from the list in the device tree:

| Name | File | What you lose |
|---|---|---|
| `RedCameraLab` | `device.mk` | nothing: it is our own changed copy of RED's camera. It still contains RED's code, so it is not here |
| `CloudMindsCamera` | `device.mk` | RED's camera, and with it 3D photos and video |
| `MPV3D` | `branding.mk` | the 3D video player |
| `ImsHydrogenOne` | `device.mk` | VoLTE. **On a carrier without 2G or 3G you then cannot call at all** |
| `Photos`, `CloudmindsLauncher` | `branding.mk` | that app |

We only build with everything in place. Without the first three the planning stage of the build passes; everything
else about leaving things out is untested.

## Lists

- `missing-files.sha256`: every file left out of the device tree. `CloudmindsLauncher.apk`,
  `bootanimation.zip`, `com.leia.android.lights.jar`, `ims-hydrogenone.apk` and the kernel get another
  checksum when you make them, because packing and signing differ.
- `missing-artwork.txt`: pictures left out of the patches.
- `device/red/hydrogenone/proprietary-files.txt`: files from RED's vendor partition.
