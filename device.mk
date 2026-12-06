#
# Copyright (C) 2025 The Android Open Source Project
# Copyright (C) 2025 SebaUbuntu's TWRP device tree generator
#
# SPDX-License-Identifier: Apache-2.0
#
# Copyright (C) 2024 The OrangeFox Recovery Project
# SPDX-License-Identifier: GPL-3.0-or-later
#

LOCAL_PATH := device/oneplus/macan

# Shipping API level
BOARD_SHIPPING_API_LEVEL := 34
PRODUCT_SHIPPING_API_LEVEL := 34
PRODUCT_TARGET_VNDK_VERSION := 34

# Dynamic partitions
PRODUCT_USE_DYNAMIC_PARTITIONS := true

PRODUCT_PACKAGES += \
    aera-audio-bridge \
    aera-audio-service \
    aera-gpu-probe \
    aera-browser-jail \
    lpflash \
    lpmake \
    lpunpack

PRODUCT_VENDOR_PROPERTIES += ro.hardware.egl=adreno

# EGL is initialized while recovery may temporarily mount Android's /vendor.
# Keep the bundled graphics framework pair reachable in that window, without
# changing vendor mounts or the secure-element/decryption startup ordering.
# A17 fix: vendor/lib64/libui.so is now the Android 17 copy. The system/lib64
# copy stays the original R1.0 libui.so (paired with libnativewindow.so), which
# is the combination tested on CPH2769_17.0.1.200(EX01).
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/recovery/root/vendor/lib64/libnativewindow.so:recovery/root/system/lib64/libnativewindow.so \
    $(LOCAL_PATH)/recovery/system-lib64/libui.so:recovery/root/system/lib64/libui.so

# OTA certs
PRODUCT_EXTRA_RECOVERY_KEYS += \
	$(LOCAL_PATH)/security/local_OTA \
	$(LOCAL_PATH)/security/special_OTA

# Soong namespaces
PRODUCT_SOONG_NAMESPACES += $(LOCAL_PATH)

# AERA-specific settings
$(call inherit-product, $(LOCAL_PATH)/aera_macan.mk)
#
