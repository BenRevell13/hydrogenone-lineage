# Monitor over USB-C (parked)

The kernel's DisplayPort driver works with a USB-C to HDMI adapter. None of this is in the
build yet; it was tested by hand on one monitor, with the source-built kernel.

- **Blank picture:** the kernel refused the frames with `Buffer size=33177600, expected
  size=33316864`, because a plain buffer was declared as compressed. These properties,
  followed by a restart of the graphics services and Android, fixed it:
  `vendor.gralloc.disable_ubwc=1`, `vendor.gralloc.enable_fb_ubwc=0`. Which of the two is
  needed, and the battery cost, is not known.
- **Resolution:** `vendor.display.hdmi_cfg_idx` takes the CEA mode number, not a position
  in the list. 16 is 1920x1080 at 60 Hz.
- **Desktop mode:** `settings put global force_desktop_mode_on_external_displays 1` and
  `enable_freeform_support 1`, then restart Android. Windows, a Bluetooth mouse and
  fullscreen video worked.

Open problems:

- Sound stays on the phone, although the link reports audio support.
- The picture may not come back after the phone sleeps (`NOTIFY_CONNECT timed out`).
  Reconnecting the adapter brings it back.
- One adapter chose 4K at 60 Hz with a single lane.
