// Pre-Android-14 libui ABI for the QTI Codec2 HAL.
//
// vendor.qti.media.c2@1.0-service (32-bit, built for Android 13) links
// libcodec2_vndk.so, which calls the old GraphicBufferMapper entry points:
//
//   status_t lock(const native_handle_t* handle, uint32_t usage, const Rect&,
//                 void** vaddr, int32_t* bytesPerPixel, int32_t* bytesPerStride)
//   status_t unlock(const native_handle_t* handle)
//
// Android 16 replaced both with new signatures (lock() returns
// ui::Result<LockResult> and takes a release fence, unlock() takes an out-fence
// pointer), so the old symbols are gone and the service dies at load time:
//
//   CANNOT LINK EXECUTABLE ".../vendor.qti.media.c2@1.0-service":
//     cannot locate symbol "_ZN7android19GraphicBufferMapper6unlockEPK13native_handle"
//     referenced by "/vendor/lib/libcodec2_vndk.so"
//
// Without that service nothing provides the "default" Codec2 component store,
// so mediaserver's MediaCodecList::getRemoteInstance() blocks forever, which in
// turn blocks cameraserver's provider enumeration (HeicEncoderInfoManager asks
// for the codec list) and all media playback.
//
// The mangled names are non-static member functions, so the replacements get
// (this, handle, ...) and forward to the surviving A16 overloads. The old lock()
// reported bytesPerPixel/bytesPerStride; A16 only has the four-argument
// status_t variant, so those two outputs are reported as "unknown" (-1).

#include <android/log.h>
#include <dlfcn.h>
#include <stdint.h>

#define LOGI(...) __android_log_print(ANDROID_LOG_INFO, "libuicompat", __VA_ARGS__)

namespace {

// system/core/libcutils/include/cutils/native_handle.h
struct NativeHandle {
    int version;
    int numFds;
    int numInts;
    int data[0];
};

constexpr const char kNewUnlockSymbol[] =
        "_ZN7android19GraphicBufferMapper6unlockEPK13native_handle"
        "PNS_4base14unique_fd_implINS4_13DefaultCloserEEE";
constexpr const char kLock4Symbol[] =
        "_ZN7android19GraphicBufferMapper4lockEPK13native_handlejRKNS_4RectEPPv";

// status_t unlock(GraphicBufferMapper* self, const native_handle_t* handle,
//                 android::base::unique_fd* outFence)
using NewUnlockFn = int32_t (*)(void*, const NativeHandle*, void*);
// status_t lock(GraphicBufferMapper* self, const native_handle_t* handle,
//               uint32_t usage, const Rect& bounds, void** vaddr)
using Lock4Fn = int32_t (*)(void*, const NativeHandle*, uint32_t, const void*, void**);

}  // namespace

extern "C" int32_t _ZN7android19GraphicBufferMapper6unlockEPK13native_handle(
        void* self, const NativeHandle* handle)
        __asm__("_ZN7android19GraphicBufferMapper6unlockEPK13native_handle");

extern "C" int32_t _ZN7android19GraphicBufferMapper6unlockEPK13native_handle(
        void* self, const NativeHandle* handle) {
    static NewUnlockFn newUnlock = nullptr;
    if (!newUnlock) {
        newUnlock = reinterpret_cast<NewUnlockFn>(dlsym(RTLD_NEXT, kNewUnlockSymbol));
        if (!newUnlock) {
            LOGI("libui has no new-style GraphicBufferMapper::unlock, giving up");
            return -1;  // -EINVAL
        }
    }
    return newUnlock(self, handle, nullptr /* no out fence wanted */);
}

extern "C" int32_t _ZN7android19GraphicBufferMapper4lockEPK13native_handlejRKNS_4RectEPPvPiS9_(
        void* self, const NativeHandle* handle, uint32_t usage, const void* bounds, void** vaddr,
        int32_t* outBytesPerPixel, int32_t* outBytesPerStride)
        __asm__("_ZN7android19GraphicBufferMapper4lockEPK13native_handlejRKNS_4RectEPPvPiS9_");

extern "C" int32_t _ZN7android19GraphicBufferMapper4lockEPK13native_handlejRKNS_4RectEPPvPiS9_(
        void* self, const NativeHandle* handle, uint32_t usage, const void* bounds, void** vaddr,
        int32_t* outBytesPerPixel, int32_t* outBytesPerStride) {
    static Lock4Fn lock4 = nullptr;
    if (!lock4) {
        lock4 = reinterpret_cast<Lock4Fn>(dlsym(RTLD_NEXT, kLock4Symbol));
        if (!lock4) {
            LOGI("libui has no four-argument GraphicBufferMapper::lock, giving up");
            return -1;
        }
    }

    // A16 dropped these two outputs for gralloc >= 4; -1 means "ask the mapper".
    if (outBytesPerPixel) *outBytesPerPixel = -1;
    if (outBytesPerStride) *outBytesPerStride = -1;
    return lock4(self, handle, usage, bounds, vaddr);
}

// libcodec2_hidl@1.0.so (Codec2 HIDL client, Android 13) also references
//   sp<IGraphicBufferProducer> GraphicBufferSource::getHGraphicBufferProducer() const
// but A16's libstagefright no longer has GraphicBufferSource at all. Nothing in
// the Codec2 component store needs a producer during codec enumeration, so a
// null (empty sp<>) stub is enough to get the HAL loaded; if the path is ever
// used the caller sees "no producer" instead of the process failing to start.
extern "C" void* _ZNK7android19GraphicBufferSource25getHGraphicBufferProducerEv(const void* self)
        __asm__("_ZNK7android19GraphicBufferSource25getHGraphicBufferProducerEv");

extern "C" void* _ZNK7android19GraphicBufferSource25getHGraphicBufferProducerEv(const void* self) {
    (void)self;
    LOGI("GraphicBufferSource::getHGraphicBufferProducer() stub: no producer");
    return nullptr;
}
