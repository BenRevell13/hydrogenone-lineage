# RED look: first, so its files and properties win over the defaults
include device/red/hydrogenone/branding.mk

# Inherit some common Lineage stuff.
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit.mk)
$(call inherit-product, vendor/lineage/config/common_full_phone.mk)

$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base_telephony.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/product_launched_with_n_mr1.mk)

# Vendor blobs
$(call inherit-product, vendor/red/hydrogenone/hydrogenone-vendor.mk)

# Device
$(call inherit-product, device/red/hydrogenone/device.mk)

# Device identifiers
PRODUCT_DEVICE := hydrogenone
PRODUCT_NAME := lineage_hydrogenone
PRODUCT_BRAND := RED
PRODUCT_MODEL := RED Hydrogen One
PRODUCT_MANUFACTURER := RED
PRODUCT_RELEASE_NAME := hydrogenone

PRODUCT_ACTIONABLE_COMPATIBLE_PROPERTY_DISABLE := true
PRODUCT_COMPATIBLE_PROPERTY_OVERRIDE := true


