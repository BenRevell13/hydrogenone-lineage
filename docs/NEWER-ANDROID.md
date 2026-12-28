# Going beyond Android 11

**Done:** Android 15 runs on both models since December 2026; see
[../android15/](../android15/README.md). This page is the plan that we started from.

LineageOS has `lineage-22.2` (Android 15) branches for other msm8998 phones: OnePlus 5
and 5T, Xiaomi and Essential. Their kernel is 4.4.302 with features that newer Android
versions need. The Hydrogen One came with RED's 4.4.153 binary, so the kernel comes first:

1. Keep Android 11 as the working reference.
2. Boot a source-built kernel on Android 11. **Working since December 2026, still being
   tested; see [kernel-source/](../kernel-source/README.md).** Needed for RED's hardware: device tree,
   display panel with its 2D/3D switch, LM36923H 3D backlight, touch, cameras,
   fingerprint, audio and charging. The stock kernel's configuration can be read from
   `/proc/config.gz`. It only loads signed modules, so Wi-Fi must be rebuilt too.
3. Replace the stock vendor partition step by step with source-built parts from the
   other msm8998 phones, keeping RED's and Leia's where there is no alternative.
4. Move to Android 15 and port the framework changes again.

## What a source-built kernel needs

This was the comparison we started from. Touch, 3D backlight, speakers and exFAT have since
been added; the `/proc` entries and the rear connector are still missing.

We compared the stock kernel with LineageOS's OnePlus 5 kernel (`lineage-22.2`) by
options, function names and device tree. Nearly everything is there. Missing:

| Part | Plan |
|---|---|
| Synaptics DSX touch (TD4302 panel) | open drivers in other msm8998 kernels |
| TI LM36923H 3D backlight | about 10 small functions, to be rewritten |
| Two NXP TFA9894 speaker amplifiers | open drivers found for older chips only |
| Wi-Fi/Bluetooth addresses and model in `/proc` | small driver to be rewritten |
| Rear accessory connector | optional |
| exFAT | other open versions exist |

The panel's data, including its three display configurations, is in the stock device
tree. Names cannot show changes inside shared functions, so cameras, charging and
display may still hold surprises. The stock source is not known to be available.
