# RED's stock camera (com.cloudminds.camera 3.9.10), unmodified and RED-signed.
# Privileged as on stock: the vendor policy lets priv_app read the camera props.
# Soong's android_app_import stores the JNI libraries uncompressed, which strips
# the v2 signature, so install the APK verbatim with its libraries next to it.
LOCAL_PATH := $(call my-dir)

ifneq ($(wildcard $(LOCAL_PATH)/CloudMindsCamera.apk),)
include $(CLEAR_VARS)
LOCAL_MODULE := CloudMindsCamera
LOCAL_MODULE_CLASS := APPS
LOCAL_MODULE_TAGS := optional
LOCAL_MODULE_SUFFIX := $(COMMON_ANDROID_PACKAGE_SUFFIX)
LOCAL_SRC_FILES := CloudMindsCamera.apk
LOCAL_REPLACE_PREBUILT_APK_INSTALLED := $(LOCAL_PATH)/CloudMindsCamera.apk
LOCAL_CERTIFICATE := PRESIGNED
LOCAL_PRIVILEGED_MODULE := true
LOCAL_DEX_PREOPT := false
# com.leia.android.lights is a dex-only import, which the uses-library check cannot see
LOCAL_ENFORCE_USES_LIBRARIES := false
LOCAL_MULTILIB := 64
LOCAL_PREBUILT_JNI_LIBS := $(patsubst $(LOCAL_PATH)/%,%,$(wildcard $(LOCAL_PATH)/lib/arm64/*.so))
LOCAL_REQUIRED_MODULES := privapp-permissions-cloudminds-camera.xml
include $(BUILD_PREBUILT)
endif

# RED Camera Lab (local.hydrogen.redcamera): the user's modified copy of the app
# above with H.265 4-view video, RAW in Auto, Astro Stack and subject tracking.
# Its native libraries are identical to RED's, so the same files are used.
ifneq ($(wildcard $(LOCAL_PATH)/RedCameraLab.apk),)
include $(CLEAR_VARS)
LOCAL_MODULE := RedCameraLab
LOCAL_MODULE_CLASS := APPS
LOCAL_MODULE_TAGS := optional
LOCAL_MODULE_SUFFIX := $(COMMON_ANDROID_PACKAGE_SUFFIX)
LOCAL_SRC_FILES := RedCameraLab.apk
LOCAL_REPLACE_PREBUILT_APK_INSTALLED := $(LOCAL_PATH)/RedCameraLab.apk
LOCAL_CERTIFICATE := PRESIGNED
LOCAL_PRIVILEGED_MODULE := true
LOCAL_DEX_PREOPT := false
# com.leia.android.lights is a dex-only import, which the uses-library check cannot see
LOCAL_ENFORCE_USES_LIBRARIES := false
LOCAL_MULTILIB := 64
LOCAL_PREBUILT_JNI_LIBS := $(patsubst $(LOCAL_PATH)/%,%,$(wildcard $(LOCAL_PATH)/lib/arm64/*.so))
LOCAL_REQUIRED_MODULES := privapp-permissions-red-camera-lab.xml
include $(BUILD_PREBUILT)
endif
