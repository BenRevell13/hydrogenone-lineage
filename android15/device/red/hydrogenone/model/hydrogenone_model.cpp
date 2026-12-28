// Tells the two Hydrogen One models apart. RED's factory code is three letters at
// offset 0x8010 of the deviceinfo partition: "TOP" is the H1T1000 (titanium) and
// "AOP" the H1A1000 (aluminium). RED's own tool (deviceftm) reads the same place, but
// also rewrites calibration data, so it is not used here. This program only reads.
#define LOG_TAG "hydrogenone_model"

#include <android-base/file.h>
#include <android-base/logging.h>
#include <android-base/properties.h>
#include <android-base/unique_fd.h>
#include <fcntl.h>

#include <string>

int main() {
    const char* path = "/dev/block/bootdevice/by-name/deviceinfo";
    android::base::unique_fd fd(open(path, O_RDONLY | O_CLOEXEC));
    char code[4] = {};
    if (fd < 0 || !android::base::ReadFullyAtOffset(fd, code, 3, 0x8010)) {
        PLOG(ERROR) << "cannot read the factory code";
        return 1;
    }
    const std::string c(code);
    const char* model = c == "TOP" ? "H1T1000" : c == "AOP" ? "H1A1000" : nullptr;
    if (model == nullptr) {
        LOG(WARNING) << "unknown factory code";
        return 0;
    }
    return android::base::SetProperty("ro.vendor.hydrogenone.model", model) ? 0 : 1;
}
