# Design notes

**Version and patch date.** The stock keymaster compares the Android version and
patch date with the boot image header (9, 2019-04). If they differ it returns error
-38 and encrypted storage does not open. `BoardConfig.mk` and the `build/make` patch
therefore keep the old values. `ro.hydrogenone.source_date` has the real source date
and Settings shows it as "Android security fixes".

**3D display.** RED's vendor service `vendor.leia.hardware.leiadisp@1.0` still works.
The `.hal` files in `interfaces/` were reconstructed from its behaviour.
`LeiaLights.java` in the framework takes the place of RED's changed LightsService and
provides `leia_lights_service` to 3D apps.

**Boot animation.** RED's `desc.txt` has three more fields (`x y 3d`) and a
background picture. The frames must be at exactly that offset or the 3D is wrong.

**Call audio.** The modem interface reports call state through
`vendor.qti.hardware.radio.am@1.0`. The small `QcRilAm` app passes it to the audio
system; without it calls are silent.

**VoLTE.** Android 11 looks for an IMS service only if the feature
`android.hardware.telephony.ims` is declared. RED's IMS app then needs the patches in
`tools/ims/make_ims.py`: the video call parts are switched off because their
libraries are not ported.

**Camera.** `GLSurfaceView` in Android 11 could lose a "finished drawing" callback when
two redraws overlapped, which froze RED's camera. The `frameworks/base` patch fixes it.

**Model number.** H1A1000 and H1T1000 are told apart by a property that the stock
vendor sets from factory data.
