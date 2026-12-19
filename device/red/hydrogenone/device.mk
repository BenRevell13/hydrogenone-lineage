LOCAL_PATH := device/red/hydrogenone

# Device originally launched on Android 8.1 / API 27
PRODUCT_SHIPPING_API_LEVEL := 27

# Soong namespace
PRODUCT_SOONG_NAMESPACES += \
    $(LOCAL_PATH)

# A/B OTA framework
PRODUCT_PACKAGES += \
    update_engine

# Android 9 VNDK snapshot for the stock vendor partition
PRODUCT_PACKAGES += \
    vndk_v28_arm64

# Include Android 9 VNDK compatibility
PRODUCT_EXTRA_VNDK_VERSIONS := 28

# Display density. RED's vendor init.qcom.early_boot.sh sets this too, but on
# Android 11 that happens after SurfaceFlinger has read it (UI fell back to 213).
PRODUCT_SYSTEM_DEFAULT_PROPERTIES += \
    ro.sf.lcd_density=560

# Lightfield (3D) display: RED/Leia app library
PRODUCT_PACKAGES += \
    com.leia.android.lights \
    com.leia.android.lights.xml

# Qualcomm CAF project mappings
$(call inherit-product-if-exists, hardware/qcom-caf/common/common.mk)

# Legacy Android Verified Boot 1.0 / dm-verity
PRODUCT_SUPPORTS_VERITY := true
PRODUCT_SUPPORTS_VERITY_FEC := true
PRODUCT_SYSTEM_VERITY_PARTITION := /dev/block/bootdevice/by-name/system

# Legacy dm-verity signing key
PRODUCT_VERITY_SIGNING_KEY := build/make/target/product/security/verity

# Temporary bring-up properties
PRODUCT_SYSTEM_DEFAULT_PROPERTIES += \
    ro.secure=0 \
    ro.adb.secure=0 \
    persist.sys.usb.config=adb

# Google apps (MindTheGapps, Android 11 "rho" branch, in vendor/gapps)
$(call inherit-product-if-exists, vendor/gapps/arm64/arm64-vendor.mk)

# Hardware key configuration (two-stage camera button)
DEVICE_PACKAGE_OVERLAYS += $(LOCAL_PATH)/overlay

# Voice call audio: RIL -> audio HAL parameter bridge
PRODUCT_PACKAGES += \
    QcRilAm

# Google Photos, built in as on stock (the RED camera opens it)
PRODUCT_PACKAGES += \
    Photos

# RED camera
PRODUCT_PACKAGES += \
    CloudMindsCamera

# Properties RED kept in the stock system partition (hydrogen_generic.prop).
# Camera: expose the second lenses, dual-camera processing. Telephony: LTE.
PRODUCT_SYSTEM_DEFAULT_PROPERTIES += \
    persist.vendor.camera.expose.aux=1 \
    persist.vendor.camera.sat.enable=1 \
    persist.vendor.camera.halpp=1 \
    persist.vendor.camera.dualfov.jpegnum=3 \
    persist.vendor.camera.preview.ubwc=0 \
    vendor.camera.aux.packagelist=org.codeaurora.snapcam,com.cloudminds.camera,local.hydrogen.redcamera \
    persist.camera.is.buffer_delay=30 \
    media.settings.xml=/vendor/etc/media_profiles_vendor.xml \
    vidc.enc.dcvs.extra-buff-count=2 \
    ro.config.camera.platform.version.cloudminds=2.0 \
    ro.config.camera.platform.version2.cloudminds=2.0 \
    ro.telephony.default_network=22,22

# Factory data partition (3D camera calibration)
PRODUCT_PACKAGES += \
    init.hydrogenone.ftd.rc

# Model number (H1A1000 / H1T1000) for Settings
PRODUCT_PACKAGES += \
    init.hydrogenone.model.rc

# Modified RED camera, installed next to the original
PRODUCT_PACKAGES += \
    RedCameraLab

# Fingerprint: uinput access for the FPC HAL, and the feature flag so the
# framework starts its fingerprint service
PRODUCT_PACKAGES += \
    init.hydrogenone.fps.rc

# Front RGB light: let the light HAL blink it
PRODUCT_PACKAGES += \
    init.hydrogenone.leds.rc
PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.fingerprint.xml:$(TARGET_COPY_OUT_SYSTEM)/etc/permissions/android.hardware.fingerprint.xml

# NFC: the NXP chip's driver and HAL are in the kernel and stock vendor. Android's
# NFC service and tag reader must be added here; nothing else pulls them in.
PRODUCT_PACKAGES += \
    NfcNci \
    Tag \
    com.android.nfc_extras

# VoLTE: RED's IMS service. Android 11 only looks for one when the feature is
# declared. The property marks VoLTE as available, as RED's stock system did.
PRODUCT_PACKAGES += \
    ImsHydrogenOne
PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.telephony.ims.xml:$(TARGET_COPY_OUT_SYSTEM)/etc/permissions/android.hardware.telephony.ims.xml
PRODUCT_SYSTEM_DEFAULT_PROPERTIES += \
    persist.dbg.volte_avail_ovr=1

# Date of the LineageOS 18.1 source this build contains, shown in Settings.
# Update it after every repo sync. The official security patch date must stay at
# 2019-04-05: keymaster compares it with RED's boot image, and storage does not
# decrypt if they differ.
PRODUCT_SYSTEM_DEFAULT_PROPERTIES += \
    ro.hydrogenone.source_date=2026-12-16

# Marks slot B "booted successfully" so the bootloader never falls back to stock slot A
PRODUCT_PACKAGES += \
    update_verifier

# Audio device list with the earpiece. Android 11 reads the vendor's simpler list,
# which has no earpiece, so calls could only use the loudspeaker.
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/audio/audio_policy_configuration.xml:$(TARGET_COPY_OUT_SYSTEM)/etc/hydrogenone/audio_policy_configuration.xml

# 3D video player for files that RED's own player does not open
PRODUCT_PACKAGES += \
    MPV3D

# RED File Manager; the XML hides the icon of Android's own Files app
PRODUCT_PACKAGES += \
    CloudmindsFileManager
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/branding/filemanager/hydrogenone-filemanager.xml:$(TARGET_COPY_OUT_SYSTEM)/etc/sysconfig/hydrogenone-filemanager.xml
