# RED Hydrogen One stock look: launcher, wallpaper, boot animation and sounds.
# Included (not inherited) from lineage_hydrogenone.mk so these copy files and
# properties come first and win over the AOSP/Lineage defaults.
BRANDING_PATH := device/red/hydrogenone/branding

PRODUCT_PACKAGES += \
    CloudmindsLauncher \
    $(if $(wildcard device/red/hydrogenone/branding/mpv3d/MPV3D.apk),MPV3D) \
    Photos \
    init.hydrogenone.bootanim.rc

DEVICE_PACKAGE_OVERLAYS += $(BRANDING_PATH)/overlay


PRODUCT_COPY_FILES += \
    $(foreach d,ringtones notifications alarms ui, \
        $(foreach f,$(notdir $(wildcard $(BRANDING_PATH)/audio/$(d)/*.ogg)), \
            $(BRANDING_PATH)/audio/$(d)/$(f):$(TARGET_COPY_OUT_PRODUCT)/media/audio/$(d)/$(f)))

# Stock defaults (from RED's vendor build.prop)
PRODUCT_PRODUCT_PROPERTIES += \
    ro.config.ringtone=RED_RING_01.ogg \
    ro.config.notification_sound=NT_DROID_43.ogg \
    ro.config.alarm_alert=AL_DROID_03.ogg

# Carrier variant as on the stock unlocked firmware; RED apps read it through
# android.os.Build.CM_BORQS_OPERATOR.
PRODUCT_SYSTEM_DEFAULT_PROPERTIES += \
    ro.cm.operator=OPEN_MARKET
