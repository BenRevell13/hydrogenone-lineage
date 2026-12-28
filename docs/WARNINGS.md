# Before you flash anything

- **Never erase or write the `ftd` partition.** It holds the factory calibration of
  your phone's 3D cameras. It is different on every phone and cannot be recreated.
  Back it up and keep a copy off the phone. Never put one phone's `ftd` on another.
- Unlocking or relocking the bootloader can wipe the phone, and relocking with a
  modified system can stop it from starting. Our phone was not relocked by hand.
- Keep the stock Android 9 system in the other slot so that you can go back.
- Android 15 needs the phone erased when coming from Android 9 or 11, and again when
  going back.
- Android 11 only: do not raise the Android version or patch date in the boot image or in
  `build/make`. Encrypted storage then no longer opens.
- Do not rely on this build for emergency calls.
