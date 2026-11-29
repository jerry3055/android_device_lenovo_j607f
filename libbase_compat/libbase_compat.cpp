/*
 * Device-side compatibility shim for the stock Lenovo/Qualcomm A13 sensor HAL.
 *
 * A14 removed this libbase overload:
 *   bool android::base::WriteStringToFd(const std::string&, borrowed_fd);
 * keeping only the std::string_view one. The prebuilt HAL on this device still
 * needs the old mangled symbol, so it fails to link and the sensor HAL never
 * registers. This library is attached to that one binary through DT_NEEDED (see
 * scripts/patch_compat_needed.sh); LD_PRELOAD is not an option because init
 * starts the HAL AT_SECURE, which makes bionic drop LD_PRELOAD.
 */

#include <errno.h>
#include <string.h>
#include <unistd.h>

#include <string>

#include <android-base/unique_fd.h>

namespace android {
namespace base {

bool WriteStringToFd(const std::string& content, borrowed_fd fd) {
  const char* p = content.data();
  size_t left = content.size();
  while (left > 0) {
    ssize_t n = write(fd.get(), p, left);
    if (n < 0) {
      if (errno == EINTR) {
        continue;
      }
      return false;
    }
    p += n;
    left -= n;
  }
  return true;
}

}  // namespace base
}  // namespace android
