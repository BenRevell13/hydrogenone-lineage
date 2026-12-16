DEVICE_PATH := device/red/hydrogenone

# Architecture
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-a
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_ABI2 :=
TARGET_CPU_VARIANT := generic

TARGET_2ND_ARCH := arm
TARGET_2ND_ARCH_VARIANT := armv8-a
TARGET_2ND_CPU_ABI := armeabi-v7a
TARGET_2ND_CPU_ABI2 := armeabi
TARGET_2ND_CPU_VARIANT := generic

# Platform
TARGET_BOARD_PLATFORM := msm8998
TARGET_BOOTLOADER_BOARD_NAME := msm8998
TARGET_BOARD_PLATFORM_GPU := qcom-adreno540

# Bootloader
TARGET_NO_BOOTLOADER := true
TARGET_NO_RADIOIMAGE := true

# Qualcomm hardware full-disk encryption
TARGET_HW_DISK_ENCRYPTION := true

# A/B
AB_OTA_UPDATER := true
AB_OTA_PARTITIONS += \
    boot \
    system \
    vendor

# System-as-root

# Prebuilt stock kernel
TARGET_PREBUILT_KERNEL := $(DEVICE_PATH)/prebuilt/kernel
BOARD_KERNEL_IMAGE_NAME := kernel

# Boot image
BOARD_BOOTIMAGE_PARTITION_SIZE := 67108864
BOARD_KERNEL_PAGESIZE := 4096

BOARD_KERNEL_CMDLINE := \
    console=ttyMSM0,115200,n8 \
    androidboot.console=ttyMSM0 \
    earlycon=msm_serial_dm,0xc1b0000 \
    androidboot.hardware=qcom \
    user_debug=31 \
    msm_rtb.filter=0x37 \
    ehci-hcd.park=3 \
    lpm_levels.sleep_disabled=1 \
    sched_enable_hmp=1 \
    sched_enable_power_aware=1 \
    service_locator.enable=1 \
    swiotlb=2048 \
    androidboot.configfs=true \
    androidboot.usbcontroller=a800000.dwc3 \
    firmware_class.path=/vendor/firmware_mnt/image \
    loop.max_part=7 \


# Partitions
BOARD_SYSTEMIMAGE_PARTITION_SIZE := 4294967296
BOARD_USERDATAIMAGE_PARTITION_SIZE := 239015325696


# Filesystems
BOARD_SYSTEMIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_USERDATAIMAGE_FILE_SYSTEM_TYPE := ext4

# Recovery
TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/rootdir/etc/fstab.qcom

# Crypto
TW_INCLUDE_CRYPTO := true
TW_INCLUDE_FBE := true

# VNDK / API
# Build current platform VNDK; include v28 snapshot for stock Android 9 vendor
BOARD_VNDK_VERSION := current

# Treble
PRODUCT_FULL_TREBLE_OVERRIDE := true

# SELinux
BOARD_VENDOR_SEPOLICY_DIRS += \
    $(DEVICE_PATH)/sepolicy/vendor
BOARD_PLAT_PRIVATE_SEPOLICY_DIR += \
    $(DEVICE_PATH)/sepolicy/private

# Qualcomm CAF hardware paths
BOARD_USES_QCOM_HARDWARE := true

SRC_AUDIO_HAL_DIR := hardware/qcom-caf/msm8998/audio
SRC_DISPLAY_HAL_DIR := hardware/qcom-caf/msm8998/display
SRC_MEDIA_HAL_DIR := hardware/qcom-caf/msm8998/media

# Qualcomm graphics stack
TARGET_USES_GRALLOC1 := true
TARGET_USES_HWC2 := true

# Stock boot image uses header version 1
BOARD_BOOT_HEADER_VERSION := 1

# Stock boot image header
BOARD_MKBOOTIMG_ARGS += --header_version $(BOARD_BOOT_HEADER_VERSION)

# The bootloader hands the header's OS version/patch level to the QSEE
# keymaster TA, which rejects configure() (-38) unless they match what the
# stock Pie keymaster HAL sends. Keep these equal to the stock Pie values.
# (Placed after the build's own --os_version args, so these win.)
BOARD_MKBOOTIMG_ARGS += --os_version 9 --os_patch_level 2019-04-05

# Stock bootloader supplies root=/dev/dm-0 and skip_initramfs
BOARD_BUILD_SYSTEM_ROOT_IMAGE := true

# Initial unlocked bootloader bring-up
BOARD_AVB_ENABLE := false

# Separate vendor partition
TARGET_COPY_OUT_VENDOR := vendor

# RED boot animation (frames from stock, desc.txt trimmed for Android 11, the
# stock boot sound added as part0/audio.wav). Read by vendor/lineage/bootanimation.
TARGET_BOOTANIMATION := $(DEVICE_PATH)/branding/media/bootanimation.zip

# Mount point for RED's factory data partition (per-device 3D camera calibration
# etc.). Mounted by init/init.hydrogenone.ftd.rc; the folder must exist in /.
BOARD_ROOT_EXTRA_FOLDERS += ftd
