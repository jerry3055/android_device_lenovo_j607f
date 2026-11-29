#!/bin/bash
# Add a DT_NEEDED entry for one of the device's A13->A16 compat shims to a
# prebuilt blob, so the shim is loaded with the library that needs it.
#
# Why not LD_PRELOAD: init-spawned services are AT_SECURE.  SELinux sets
# bprm->secureexec on every domain transition unless process:noatsecure is
# granted, and system/sepolicy neverallow's that for init
# ("neverallow init *:process noatsecure;").  bionic's
# __libc_init_AT_SECURE() therefore deletes LD_PRELOAD/LD_DEBUG from the
# environment before the linker ever looks at them, so the "setenv LD_PRELOAD"
# lines these HAL rc files used to carry were silently doing nothing.
#
# DT_NEEDED is the supported equivalent: the shim lands in the library's own
# local group, ahead of the first dependency that fails to resolve its symbol,
# and it also works for the /system processes that dlopen these vendor libs.
#
# Idempotent: files that already carry the entry are left alone.  Run this again
# if the blob tree is re-extracted from a stock dump.
#
# Usage: device/lenovo/J607F/scripts/patch_compat_needed.sh [--check]
set -euo pipefail

TOP=$(cd "$(dirname "$0")/../../../.." && pwd)
BLOB="$TOP/vendor/lenovo/J607Z/proprietary/vendor"
PATCHELF="$TOP/prebuilts/extract-tools/linux-x86/bin/patchelf-0_18"

check_only=false
if [[ ${1:-} == --check ]]; then
    check_only=true
fi

# <blob path relative to $BLOB>  <shim soname>
TARGETS=(
    # android::base::WriteStringToFd(std::string const&, borrowed_fd)
    "bin/hw/android.hardware.sensors@2.0-service.multihal libbase_compat.so"
    "lib/hw/android.hardware.health@2.0-impl-2.1-qti.so libbase_compat.so"
    "lib64/hw/android.hardware.health@2.0-impl-2.1-qti.so libbase_compat.so"
    # android::GraphicBufferMapper::lock/unlock(native_handle const*, ...)
    # and android::GraphicBufferSource::getHGraphicBufferProducer()
    "lib/libcodec2_vndk.so libuicompat.so"
    "lib64/libcodec2_vndk.so libuicompat.so"
    "lib/libcodec2_hidl@1.0.so libbase_compat.so libuicompat.so"
    "lib64/libcodec2_hidl@1.0.so libbase_compat.so libuicompat.so"
    "lib/libstagefright_softomx.so libuicompat.so"
    "lib64/libstagefright_softomx.so libuicompat.so"
    # BoringSSL's CBS_init(), dropped from the exported symbol table in A16
    "lib64/libwvhidl@1.3.so libdrmshim.so"
    "lib64/libwvhidl.so libdrmshim.so"
    # camx dlclose()s the same handle twice in EEPROMData::~EEPROMData(); the
    # A16 linker aborts on a double unload, so make dlclose() a no-op for it.
    "lib64/hw/camera.qcom.so libdlcompat.so"
)

rc=0
for entry in "${TARGETS[@]}"; do
    read -r rel shims <<<"$entry"
    file="$BLOB/$rel"
    if [[ ! -f $file ]]; then
        echo "missing: $rel" >&2
        rc=1
        continue
    fi
    for shim in $shims; do
        if readelf -dW "$file" | grep -q "\[$shim\]"; then
            echo "ok      $rel  ($shim)"
            continue
        fi
        if $check_only; then
            echo "MISSING $rel  ($shim)"
            rc=1
            continue
        fi
        "$PATCHELF" --add-needed "$shim" "$file"
        echo "patched $rel  (+$shim)"
    done
done
exit $rc
