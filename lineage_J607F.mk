#
# Copyright (C) 2021 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

# Inherit from those products. Most specific first.
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base.mk)

# Inherit from J607F device
$(call inherit-product, device/lenovo/J607F/device.mk)

# Inherit some common LineageOS stuff.  This tablet has no cellular radio (no SIM
# slot, no RF baseband), so use Lineage's Wi-Fi-only tablet product: it drops the
# telephony apps and applies vendor/lineage/overlay/wifionly, which switches off
# the voice/SMS/mobile-data capability flags, the "mobile" network attributes and
# the Settings entries for calls/SIM/mobile plan.
$(call inherit-product, vendor/lineage/config/common_full_tablet_wifionly.mk)

# Boot in Simplified Chinese on China Standard Time, written straight into
# /system/build.prop:
#  * ro.product.locale is generated from the FIRST entry of PRODUCT_LOCALES
#    (build/soong/scripts/gen_build_prop.py, joined to soong via
#    soong_config.mk's ProductLocales), and full_base.mk seeds that list with
#    en_US - so promote zh_CN to the front here, after the inherits.  The rest
#    of the list is untouched, so every language stays available in Settings.
#  * persist.sys.locale / persist.sys.timezone seed the initial locale list and
#    java.util.TimeZone.getDefault() before any network sync.  Like all
#    persist.* properties they only apply while /data/property has no stored
#    value yet, so an already-configured device keeps whatever the user chose.
#  PRODUCT_DEFAULT_LOCALE has no consumer in this build system, and
#  PRODUCT_PROPERTY_OVERRIDES never reached the generated build.prop either -
#  that is why the first attempt at this had no effect.
PRODUCT_LOCALES := zh_CN $(filter-out zh_CN,$(PRODUCT_LOCALES))
PRODUCT_SYSTEM_PROPERTIES += \
    persist.sys.locale=zh-CN \
    persist.sys.timezone=Asia/Shanghai

# Legacy 4.19 kernel cannot meet FCM6 kernel config requirements
PRODUCT_OTA_ENFORCE_VINTF_KERNEL_REQUIREMENTS := false

# The Bluetooth app (packages/modules/Bluetooth) is signed with
# vendor/lineage-priv/keys/bluetooth.x509.pem ("certificate: bluetooth"), but the
# platform's mac_permissions.xml maps seinfo=bluetooth to
# MAINLINE_BLUETOOTH_SEPOLICY_DEV_CERTIFICATES, which build/make defaults to the
# AOSP testkey unless com.google.android.bt is in PRODUCT_PACKAGES.  With the
# keys mismatched com.android.bluetooth gets seinfo=default, and since it runs
# under the shared uid android.uid.bluetooth (1002, below AID_APP_START) no
# seapp_contexts rule matches: seapp_context_lookup fails and zygote aborts the
# app ("JNI FatalError ... selinux_android_setcontext").  Point the variable at
# the same key directory so the signer matches.
PRODUCT_MAINLINE_BLUETOOTH_SEPOLICY_DEV_CERTIFICATES := vendor/lineage-priv/keys

TARGET_BOOT_ANIMATION_RES := 1080
TARGET_INCLUDE_LIVE_WALLPAPERS := false

# Enable 2-Pane Layout
PRODUCT_PACKAGES += \
    androidx.window.extensions

# Overlays
PRODUCT_PACKAGES += \
    WifiResCommon \
    SystemUIOverlayArnoz \
    NetworkStackOverlayJ607F

PRODUCT_ENFORCE_RRO_TARGETS := *
PRODUCT_ENFORCE_RRO_EXCLUDED_OVERLAYS += \
    $(LOCAL_PATH)/overlay/packages/apps/CarrierConfig

# Device identifier. This must come after all inclusions.
PRODUCT_NAME := lineage_J607F
PRODUCT_DEVICE := J607F
PRODUCT_BRAND := Lenovo
PRODUCT_MODEL := Lenovo TB-J607F
PRODUCT_MANUFACTURER := LENOVO

BUILD_FINGERPRINT := Lenovo/LenovoTB-J607F_PRC/J607F:12/SKQ1.220213.001/14.0.313_221021:user/release-keys
