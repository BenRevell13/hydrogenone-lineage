# Files that are not here

`missing-files.sha256` lists every file that we left out, with its place in the
source tree and its SHA-256. They belong to RED, Leia, Qualcomm, Google and others,
and come from the stock firmware or apps of a phone that you own. They include:

- RED's camera, launcher, sounds, boot animation, wallpaper and power-menu pictures
- the Leia client library (with access flags changed; see `prebuilt/leia/Android.bp`)
- RED's IMS app: `tools/ims/make_ims.py` patches the stock `ims.apk` and checks its hash first
- the stock kernel and boot image
- Google Photos
- RED's File Manager 2.0.0, and its `libInfoGetter.so` with one instruction changed
  (the change is described in `branding/filemanager/Android.mk`)
- MPV 3D 2022-10-30, downloaded from its author (link in `branding/mpv3d/Android.mk`)

Some entries are modified copies, so a file straight from stock will have another
hash. `branding/camera/RedCameraLab.apk` is our own modified copy of RED's camera and
is optional: remove `RedCameraLab` from `device.mk` to build without it.

## Vendor partition

The stock Android 9 vendor image is used with these changes, which are not yet
turned into one script:

- the `cryptfshw` service from this device tree (`tools/make-vendor-cryptfshw.sh`)
- SELinux and manifest entries for Leia's display service
- `ro.control_privapp_permissions=log`
- the stock `gpio-keys.kl` key layout, for the camera button
- the `android.software.secure_lock_screen` feature file
- a fix for `qseecomd`: its time service connection could close and kill it with
  SIGPIPE about 48 seconds after boot, which froze the phone
