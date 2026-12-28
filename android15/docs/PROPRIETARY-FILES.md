# Files that are not here

- `missing-files.sha256`: files left out of the device tree: RED's camera, launcher,
  sounds, boot animation and settings files, Google Photos, MPV 3D, the Leia library, our
  own changed copies of some of them, and the kernel binary.
- `missing-artwork.txt`: pictures left out of the patches. The code refers to them, so
  add pictures with these names or remove the references.
- `device/red/hydrogenone/proprietary-files.txt`: files from RED's Android 9 vendor
  partition. `./extract-files.py /path/to/unpacked/vendor` copies them and applies the
  changes that Android 15 needs.

Five settings files are plain copies from RED's vendor partition:

| Here | On the phone |
|---|---|
| `audio/audio_platform_info.xml`, `audio/mixer_paths_tasha_tfa_a3d.xml` | `/vendor/etc/` |
| `media/media_profiles_V1_0.xml` | `/vendor/etc/media_profiles_vendor.xml` |
| `wifi/WCNSS_qcom_cfg.ini` | `/vendor/etc/wifi/` |
| `keylayout/gpio-keys.kl` | `/vendor/usr/keylayout/` |

`RedCameraLab.apk` is our changed copy of RED's camera and is optional: remove
`RedCameraLab` from `device.mk`.

Our copy of RED's vendor files already had one fix that `extract-files.py` does not make:
`libdiag.so`, `libtime_genoff.so` and `libGPreqcancel_svc.so` send with `MSG_NOSIGNAL`.
Without it `qseecomd` can be killed by SIGPIPE shortly after startup, which freezes the
phone.

`prebuilt/Image.gz-dtb` is the kernel plus the phone's own device tree, taken from RED's
boot image. In that device tree the `android,fstab` entry must be disabled (we changed its
`compatible` text), because it lists only `/vendor` and stops Android 15 from mounting
`/system`.
