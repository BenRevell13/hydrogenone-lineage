#!/usr/bin/env -S PYTHONPATH=../../../tools/extract-utils python3
#
# SPDX-FileCopyrightText: 2024 The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#
import extract_utils.tools
extract_utils.tools.DEFAULT_PATCHELF_VERSION = '0_9'

import re

from extract_utils.fixups_blob import blob_fixup, blob_fixups_user_type
from extract_utils.fixups_lib import lib_fixups
from extract_utils.main import ExtractUtils, ExtractUtilsModule

blob_fixups: blob_fixups_user_type = {
    ('vendor/etc/data/dsi_config.xml', 'vendor/etc/data/netmgr_config.xml'): blob_fixup()
        .fix_xml(),
    # RED's libril has functions its rild needs; the names avoid the AOSP modules
    'vendor/lib64/libril-red.so': blob_fixup()
        .fix_soname()
        .replace_needed('librilutils.so', 'librilutils-red.so'),
    'vendor/lib64/librilutils-red.so': blob_fixup()
        .fix_soname(),
    # android::Parcel has grown since Android 9, see libdisplay_shim
    (
        'vendor/lib/hw/camera.msm8998.so',
        'vendor/lib/libsdm-disp-vndapis.so',
        'vendor/lib64/libsdm-disp-vndapis.so',
    ): blob_fixup()
        .binary_regex_replace(rb'(_ZNK?7android6)Parcel', rb'\1ParceX')
        .binary_regex_replace(rb'(_ZN8qService9IQService11)asInterface', rb'\1asInterfacX')
        .add_needed('libdisplay_shim.so'),
    # Keep the gralloc device open in eglTerminate. The driver closes it for the whole process and
    # then crashes in the next window, in system_server too. Terminate only does that: return 1.
    'vendor/lib64/egl/eglSubDriverAndroid.so': blob_fixup()
        .binary_regex_replace(
            re.escape(bytes.fromhex('f30f1ef8fd7b01a9fd430091530000f073b643f9600240f9')),
            bytes.fromhex('20008052c0035fd6fd430091530000f073b643f9600240f9')),
    'vendor/lib/egl/eglSubDriverAndroid.so': blob_fixup()
        .binary_regex_replace(
            re.escape(bytes.fromhex(
                '10b582b00e4c7c442068006870b1c16b884758b10b490c4a0c4b0090042079447a447b44fff73aed')),
            bytes.fromhex(
                '012070470e4c7c442068006870b1c16b884758b10b490c4a0c4b0090042079447a447b44fff73aed')),
    # Wait up to 5 s instead of 0.5 s for a sensor to get ready. Early in the startup of Android 15
    # half a second is sometimes too short, and the camera then reports only zeros.
    'vendor/lib/libmmcamera2_sensor_modules.so': blob_fixup()
        .binary_regex_replace(
            re.escape(bytes.fromhex(
                '0a9846f200514cf60022c1f6cd51c3f69a3201449142'
                '0a9108db49f60031cef2322108440a90099801300990')),
            bytes.fromhex(
                '09980530099011e00022c1f6cd51c3f69a3201449142'
                '0a9108db49f60031cef2322108440a90099801300990')),
    # Adds padding to the memory of the ArcSoft libraries, which read past the end of images
    'vendor/lib/libmpbase.so': blob_fixup()
        .binary_regex_replace(rb'\0malloc\0', b'\0mallo2\0')
        .binary_regex_replace(rb'\0realloc\0', b'\0reallo2\0')
        .patchelf_version('0_17_2')
        .add_needed('libarcsoft_malloc_shim.so'),
    # set_sched_policy moved from libcutils to libprocessgroup
    'vendor/lib64/libgps.utils.so': blob_fixup()
        .add_needed('libprocessgroup.so'),
    # The HIDL thread pool functions moved from libhidltransport to libhidlbase
    'vendor/bin/hw/android.hardware.drm@1.1-service.widevine': blob_fixup()
        .replace_needed('libhidltransport.so', 'libhidlbase.so'),
    # ProcessState moved from libhwbinder to libhidlbase
    'vendor/bin/imsdatadaemon': blob_fixup()
        .replace_needed('libhwbinder.so', 'libhidlbase.so'),
    'vendor/bin/hw/rild': blob_fixup()
        .replace_needed('libril.so', 'libril-red.so'),
    'vendor/lib64/libril-qc-qmi-1.so': blob_fixup()
        .replace_needed('libril.so', 'libril-red.so')
        .replace_needed('librilutils.so', 'librilutils-red.so'),
    'vendor/lib64/libril-qcril-hook-oem.so': blob_fixup()
        .replace_needed('libril.so', 'libril-red.so'),
    'vendor/lib64/libwvhidl.so': blob_fixup()
        .replace_needed('libprotobuf-cpp-lite.so', 'libprotobuf-cpp-lite-v29.so'),
    'vendor/lib64/libsettings.so': blob_fixup()
        .replace_needed('libprotobuf-cpp-full.so', 'libprotobuf-cpp-full-v29.so'),
    (
        'vendor/lib64/com.quicinc.cne.api@1.0.so',
        'vendor/lib64/com.quicinc.cne.api@1.1.so',
        'vendor/lib64/com.quicinc.cne.server@2.0.so',
        'vendor/lib64/com.quicinc.cne.server@2.1.so',
        'vendor/lib64/com.quicinc.cne.server@2.2.so',
        'vendor/lib64/com.quicinc.cne.server@2.3.so',
        'vendor/lib64/vendor.qti.data.factory@1.0.so',
        'vendor/lib64/vendor.qti.data.factory@1.1.so',
        'vendor/lib64/vendor.qti.hardware.data.dynamicdds@1.0.so',
        'vendor/lib64/vendor.qti.hardware.data.qmi@1.0.so',
        'vendor/lib64/com.fingerprints.extension@1.0.so',
        'vendor/lib64/vendor.cm.hardware.thermal3d@1.0.so',
        'vendor/lib64/vendor.display.color@1.0.so',
        'vendor/lib64/vendor.display.postproc@1.0.so',
        'vendor/lib64/vendor.leia.hardware.leiadisp@1.0.so',
        'vendor/lib64/vendor.nxp.hardware.nfc@1.0.so',
        'vendor/lib64/vendor.qti.gnss@1.0.so',
        'vendor/lib64/vendor.qti.hardware.radio.am@1.0.so',
        'vendor/lib64/vendor.qti.hardware.radio.ims@1.0.so',
        'vendor/lib64/vendor.qti.hardware.radio.lpa@1.0.so',
        'vendor/lib64/vendor.qti.hardware.radio.qcrilhook@1.0.so',
        'vendor/lib64/vendor.qti.hardware.radio.qtiradio@1.0.so',
        'vendor/lib64/vendor.qti.hardware.radio.uim@1.0.so',
        'vendor/lib64/vendor.qti.hardware.radio.uim@1.1.so',
        'vendor/lib64/vendor.qti.hardware.radio.uim_remote_client@1.0.so',
        'vendor/lib64/vendor.qti.hardware.radio.uim_remote_server@1.0.so',
        'vendor/lib64/vendor.qti.ims.rcsconfig@1.0.so',
        'vendor/lib64/vendor.qti.imsrtpservice@1.0.so',
        'vendor/lib64/vendor.qti.latency@2.0.so',
    ): blob_fixup()
        .add_needed('libhidlbase_shim.so'),
}  # fmt: skip

module = ExtractUtilsModule(
    'hydrogenone',
    'red',
    blob_fixups=blob_fixups,
    lib_fixups=lib_fixups,
    namespace_imports=[
        'device/red/hydrogenone',
        'hardware/qcom-caf/msm8998',
        'hardware/qcom-caf/wlan',
        'vendor/qcom/opensource/dataservices',
    ],
)

if __name__ == '__main__':
    ExtractUtils.device(module).run()
