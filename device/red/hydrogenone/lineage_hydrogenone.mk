# RED look; included first so its sounds/props win over AOSP and Lineage defaults
include device/red/hydrogenone/branding.mk

$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base_telephony.mk)

$(call inherit-product, device/red/hydrogenone/device.mk)
$(call inherit-product, vendor/lineage/config/common_full_phone.mk)

PRODUCT_DEVICE := hydrogenone
PRODUCT_NAME := lineage_hydrogenone
PRODUCT_BRAND := RED
PRODUCT_MODEL := RED Hydrogen One
PRODUCT_MANUFACTURER := RED

PRODUCT_GMS_CLIENTID_BASE := android-red
