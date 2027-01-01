# MPV 3D 2022-10-30: the mpv video player with Leia side-by-side, over-under and
# 2x2 (4V) modes. Unmodified release by its author, whose later versions do not work
# on the Hydrogen One:
# https://github.com/jakedowns/mpv-android/releases/tag/mpv-3d-2022-10-30
# The app is MIT licensed; it contains FFmpeg, mpv and Leia's SDK under their own terms.
# Installed verbatim: it loads its libraries straight from the APK. Its own signature
# also stops the Play Store from replacing it with the normal mpv.
LOCAL_PATH := $(call my-dir)

ifneq ($(wildcard $(LOCAL_PATH)/MPV3D.apk),)
include $(CLEAR_VARS)
LOCAL_MODULE := MPV3D
LOCAL_MODULE_CLASS := APPS
LOCAL_MODULE_TAGS := optional
LOCAL_MODULE_SUFFIX := $(COMMON_ANDROID_PACKAGE_SUFFIX)
LOCAL_SRC_FILES := MPV3D.apk
LOCAL_REPLACE_PREBUILT_APK_INSTALLED := $(LOCAL_PATH)/MPV3D.apk
LOCAL_CERTIFICATE := PRESIGNED
LOCAL_DEX_PREOPT := false
# Its optional com.leia.android.lights library is not part of this system.
LOCAL_ENFORCE_USES_LIBRARIES := false
include $(BUILD_PREBUILT)
endif
