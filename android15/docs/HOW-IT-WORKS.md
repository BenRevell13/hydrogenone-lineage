# How it works, and what cost us time

Notes for anyone porting a newer Android to this phone or to another one with Android 9
vendor files.

## RED's old files on Android 15

- **`Parcel` grew.** Libraries that build one on the stack overwrite it. `libsdm-disp-vndapis`
  and the camera HAL use a small stand-in (`libdisplay_shim`); `libperipheral_client` was
  rewritten.
- **Old HIDL libraries** miss `gBnConstructorMap`: `libhidlbase_shim`.
- **Keymaster and gatekeeper** must be RED's own services, because the bootloader loads the
  trusted app under the name `keymaster64`.
- **Adreno driver:** preloading it in zygote probably overwrote register x18 and crashed
  Bluetooth (`ro.zygote.disable_gl_preload=true` stops it). `eglTerminate` closed the graphics
  memory device of the whole process and crashed system_server, so it now returns at once.
- **ArcSoft low-light code** reads a few bytes past its buffers, which crashes with Android's
  newer memory allocator. `libarcsoft_malloc_shim` adds padding.

## Phone

- RED's radio service offers old interfaces; LineageOS's `radio@1.4-service.legacy` wraps it.
  Texts over VoLTE needed the message format translated in both directions.
- `ipa_fws.*` must be present, or the modem crashes once mobile data starts.
- Incoming VoLTE calls hung until
  `ro.telephony.block_binder_thread_on_incoming_calls=false` was set.
- Calls are silent without `QcRilAm`, which carries audio requests between modem and sound.

**No IPv4 on mobile data.** Some carriers give the phone an IPv6 address only, and Android reaches
IPv4 servers through a translation service (464xlat). On our H1T1000 it never started. RED's modem
library `libril-qc-qmi-1.so` can set `persist.vendor.net.doxlat` to `false`, and Android's `netd.rc`
then switches the translation off for mobile data. `init.hydrogenone.rc` now sets it back to `true`.
We could not read the value on that phone, but with this rule the translation starts.

To check, turn Wi-Fi off and run `adb shell ip addr`. If the mobile interface has only IPv6
addresses, there must also be one whose name starts with `v4-`. The log shows `tc qdisc add dev`
failing: Android's faster translation in the kernel does not load here, and the normal one is used.

## Sound

**Low volume.** The volume curves came from the Essential phone's device tree and made media 15 to
21 dB quieter than RED's at half volume. Media, ringtones, alarms and notifications now use RED's.

**Silent apps.** Some apps ask for the "raw" low-latency output. On this phone it needs a kernel
path that our audio service only uses together with `libadm.so`, which is not included, so every
write failed and the app was silent. Without the raw output in `audio_policy_configuration.xml`,
Android gives those apps a normal one.

## Protected video (Widevine)

RED's Android 9 Widevine service runs on Android 15 with two changes, both in `extract-files.py`:
its library needs the older `libprotobuf-cpp-lite-v29`, and the service finds the HIDL thread pool
functions in `libhidlbase`, where they moved.

Level L1, which streaming services usually want for HD, needs a key that the factory stores in each
phone. On both our phones the factory log `/ftd/KeyboxResult` says that this succeeded, yet Widevine
finds no usable key and falls back to L3 by itself.

RED's Android mounts the partition `cmlog` on `/mnt/vendor/persist/data`, and the secure Widevine app
keeps its files there. This build does not mount it. On the H1A1000 the files are still in it, but
mounting it read-only did not help: the secure app never read the key files and tried to delete its
two index files, `widevine` and `widevine.bak`. We think that they no longer match a record in the
storage chip's protected area (RPMB), but have not proved it. We do not know when that happened;
running Widevine without `cmlog` may have caused it.

**Do not mount `cmlog` writable to get HD.** The secure app would then delete those files. The
partition also holds what seem to be the phone's factory attestation keys. Before you experiment,
copy the partition and keep the copy private. The copy does not include the RPMB record, so
restoring it may not be enough. The keys belong to one phone: do not copy them to another.

## Wi-Fi drops

wpa_supplicant told the router that protected management frames (PMF) were possible, but not
the driver, because the driver picks the access point itself. The router switched PMF on and the
phone did not, and the link died after seconds. `external_wpa_supplicant_8.patch` requires PMF
when the router has it. 2.4 GHz failures at our desk went from 3 in 6 connections to 0 in 6 on the
H1T1000. The H1A1000 still loses a few; we do not know why.

## Wi-Fi hotspot

The driver sets up the hotspot in the firmware as soon as its interface is created. Android then
gives the interface another MAC address, a random one by default. The driver only noted the new
address, could not find its own hotspot under it, and never sent a beacon, while Android showed
the hotspot as on. After several starts it also ran out of addresses and Android showed an error.
Turning random addresses off does not help, because Android still sets the address. The kernel
patch closes the hotspot session and opens it again with the new address.

The driver is built without its messages, errors included. To see them, set
`BUILD_DEBUG_VERSION := 1` in `drivers/staging/qcacld-3.0/Kbuild`; in this version you must then
also remove the lines in `ol_txrx.c` that use the undeclared `tso_seg`.

With the phone's own Wi-Fi on channel 149, a PC found the 5 GHz hotspot on channel 36 in few or no
scans; with it off, in 20 of 20. Probably one radio is switching between the two channels.

## Cameras

- RED's app opens normal modes through **HAL1**, which Android 15 removed. It was ported back from
  Android 11, for the packages in `vendor.camera.aux.packagelist` only. 3D uses HAL3.
- RED's app also needs 41 Qualcomm additions to `Camera.Parameters`. It looks them up by name and
  fails silently without them.
- **All camera apps crashed after some starts** ("width must be positive"). The sensor library waits
  only 0.5 s for a sensor, and a busy start is slower than that. The library then reports a size of
  zero. We raised the wait to 5 s in `extract-files.py`: 3 timeouts in 15 starts before, 0 in 16
  after. The camera service also restarts itself if it still sees a zero size; that part has never
  been needed yet, so it is untested.
- **3D photos taken sideways were saved rotated by 90 degrees.** RED's app copies its whole screen
  configuration at startup just to fix the text size. Up to Android 11 the system kept only the
  difference; now the start orientation would stick. `ContextImpl` keeps only text size and density
  for RED's two camera packages.
- 3D needs read access to the calibration in `ftd` and `libqti-perfd-client.so` in
  `public.libraries.txt`; without the library, `libsymphonypower` crashes.
- Gallery: RED's app asks MediaProvider for an unknown column, so photos were missing until it was
  allowed.

## 3D display

Leia's service was written again inside the framework (`android.leia`, `LeiaLights`), as in the
Android 11 port. The display goes back to 2D when another app gets the focus. The boot animation
switches the 3D light on just before SurfaceFlinger starts, and stays until its sound ends.

## Two models in one build

`hydrogenone_model` reads the model from the `deviceinfo` partition, read only, so About phone shows
H1A1000 or H1T1000.

A **broken fingerprint reader** (our H1T1000) made system_server retry without end and restart the
phone. Android now waits up to 20 s for the reader and then starts without it.

## Play Protect certification

The phone is not Play Protect certified, and cannot be on this build. Certification needs the device to
pass Google's integrity check, which wants a locked bootloader and a system signed with keys Google knows.
Ours is unlocked, and the bootloader only takes a boot image signed with a public test key, so it would
fail even if it were locked. We do not spoof the check. Because of this, Google Wallet and a few apps that
insist on certification will not work.

Google Play services shows an ongoing notification, "This device isn't Play Protect certified". It comes
from `com.google.android.gms` on a channel named **Play Protect** (`uncertified_device`). To stop it,
long-press the notification and turn that category off, or Settings > Apps > Google Play services >
Notifications > Play Protect. This only hides the message; it does not turn off Play Protect's app
scanning, and it leaves the other Google Play services notifications, such as account security alerts,
alone.

## Reading a crash that happens before USB works

Hold Power and Volume Down to get to the bootloader, start a recovery that has root access, and read
`/sys/fs/pstore`. `fastboot reboot recovery` did not work for us; the bootloader menu did.
