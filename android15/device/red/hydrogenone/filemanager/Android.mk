# RED's File Manager from the stock Android 9 system (2.0.0), unmodified.
#
# libInfoGetter.so is its folder-listing library with one instruction changed. The
# original skips the first two entries of every folder, taking them for "." and "..".
# Android 11's shared storage does not list those, so two real items went missing.
# Offset 0x1688: b.gt 0x1694 (6c000054) -> b 0x1694 (03000014). "." and ".." are still
# skipped by name right after. Built-in apps load from lib/ before the copy in the APK.
LOCAL_PATH := $(call my-dir)

include $(CLEAR_VARS)
LOCAL_MODULE := CloudmindsFileManager
LOCAL_MODULE_CLASS := APPS
LOCAL_MODULE_TAGS := optional
LOCAL_MODULE_SUFFIX := $(COMMON_ANDROID_PACKAGE_SUFFIX)
LOCAL_SRC_FILES := CloudmindsFileManager.apk
LOCAL_REPLACE_PREBUILT_APK_INSTALLED := $(LOCAL_PATH)/CloudmindsFileManager.apk
LOCAL_CERTIFICATE := PRESIGNED
LOCAL_DEX_PREOPT := false
LOCAL_REQUIRED_MODULES := CloudmindsFileManager_libInfoGetter
include $(BUILD_PREBUILT)

include $(CLEAR_VARS)
LOCAL_MODULE := CloudmindsFileManager_libInfoGetter
LOCAL_MODULE_CLASS := SHARED_LIBRARIES
LOCAL_MODULE_TAGS := optional
LOCAL_MODULE_TARGET_ARCH := arm64
LOCAL_MULTILIB := 64
LOCAL_SRC_FILES := libInfoGetter.so
LOCAL_MODULE_PATH := $(TARGET_OUT)/app/CloudmindsFileManager/lib/arm64
LOCAL_INSTALLED_MODULE_STEM := libInfoGetter.so
LOCAL_STRIP_MODULE := false
LOCAL_CHECK_ELF_FILES := false
include $(BUILD_PREBUILT)
