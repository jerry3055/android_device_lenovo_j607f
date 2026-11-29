// BoringSSL's CBS_init() for the stock Widevine HIDL HAL.
//
// libwvhidl.so (Qualcomm's Widevine HAL, built for Android 13) takes the
// Widevine provisioning certificate apart with
//
//   wvcdm::ExtractExtensionValueFromCertificate()
//     CBS_init(&cbs, data, len)
//     PKCS7_get_certificates(&cbs, &certs)
//
// Android 16's BoringSSL still exports the CBS_get_* helpers but dropped
// CBS_init/CBS_len from the exported symbol table, so the HAL dies at load
// time and init restarts it forever:
//
//   CANNOT LINK EXECUTABLE ".../android.hardware.drm@1.3-service.widevine":
//     cannot locate symbol "CBS_init" referenced by "/vendor/lib64/libwvhidl@1.3.so"
//
// CBS_init is a plain struct initialiser, so reimplementing it faithfully is
// enough (this is exactly what BoringSSL's version does).  The layout matches
// what Android 16's libcrypto uses -- {data, len}, confirmed from the
// disassembly of CBS_get_u8, which stores only those two fields -- and what the
// caller allocates on its stack (it zeroes 16 bytes before calling).

#include <stddef.h>
#include <stdint.h>

namespace {

struct Cbs {
    const uint8_t* data;
    size_t len;
};

}  // namespace

extern "C" int CBS_init(Cbs* cbs, const uint8_t* data, size_t len) {
    if (cbs == nullptr) return 0;
    // Same validation as BoringSSL: a NULL buffer is only valid when empty.
    if (data == nullptr && len != 0) return 0;
    cbs->data = data;
    cbs->len = len;
    return 1;
}
