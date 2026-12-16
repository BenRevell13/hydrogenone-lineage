# Going beyond Android 11

LineageOS has `lineage-22.2` (Android 15) branches for other msm8998 phones: OnePlus 5
and 5T, Xiaomi and Essential. Their kernel is 4.4.302 with features that newer Android
versions need. The Hydrogen One runs RED's 4.4.153 binary, so the kernel comes first:

1. Keep Android 11 as the working reference.
2. Boot a source-built kernel on Android 11. Needed for RED's hardware: device tree,
   display panel with its 2D/3D switch, LM36923H 3D backlight, touch, cameras,
   fingerprint, audio and charging. The stock kernel's configuration can be read from
   `/proc/config.gz`. It only loads signed modules, so Wi-Fi must be rebuilt too.
3. Replace the stock vendor partition step by step with source-built parts from the
   other msm8998 phones, keeping RED's and Leia's where there is no alternative.
4. Move to Android 15 and port the framework changes again.

The kernel is GPL v2 software, so RED's source for it would help most.
