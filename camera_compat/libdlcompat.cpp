// Legacy dlclose() semantics for the vendor camera stack.
//
// The QTI camx binary (camera.qcom.so, built for Android 13) calls dlclose()
// twice on the same library handle on its EEPROM probe/teardown path
// (CamX::EEPROMData::~EEPROMData() -> OsUtils::LibUnmap()).  Android 13's linker
// just dropped a reference count for the second call, but the Android 16 linker
// treats a close of an already-unloaded soinfo as a programming error and
// aborts the process:
//
//   Abort message: 'soinfo=0x... is not in soinfo_list (double unload?)'
//     #01 soinfo_free
//     #02 soinfo_unload
//     #03 do_dlclose
//     #06 CamX::OsUtils::LibUnmap(void*)
//     #07 CamX::EEPROMData::~EEPROMData()
//     #08 CamX::HwEnvironment::ProbeImageSensorModules()
//
// The resulting SIGABRT makes android.hardware.camera.provider@2.4-service_64
// restart every few seconds, so the system never sees a single camera.
//
// Make repeated dlclose() calls on an already-closed handle a no-op again, i.e.
// restore the pre-Android-14 behaviour.  Only the processes that LD_PRELOAD this
// library (the camera provider) are affected.

#include <android/log.h>
#include <dlfcn.h>

#define LOGI(...) __android_log_print(ANDROID_LOG_INFO, "libdlcompat", __VA_ARGS__)

extern "C" int dlclose(void* handle) {
    // Never actually unload: the stock camx binary unloads the EEPROM modules
    // twice on its probe/teardown path and the Android 16 linker turns the
    // second close of an already-unmapped soinfo into a fatal abort.  Leaking
    // a handful of camera modules inside this one process is harmless and keeps
    // any dangling function pointer valid, which is exactly what the Android 13
    // linker effectively did for camx.
    LOGI("dlclose(%p) ignored, module stays mapped", handle);
    return 0;
}
