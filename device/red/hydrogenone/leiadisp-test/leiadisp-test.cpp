// Bring-up tool: call RED/Leia's vendor.leia.hardware.leiadisp@1.0::ILeiadisp
// directly over hwbinder, without the (not yet ported) framework.
//
// Transaction codes and argument layout were read from RED's stock
// vendor.leia.hardware.leiadisp-V1.0-java.jar (ILeiadisp$Proxy):
//   1 setColorMode(int32 mode)        -> int32
//   2 setLight(int32 level)           -> int32
//   3 setLightLimit(int32, int32)     -> int32
// Stock LightsService defaults: color mode 0 = 2D, 5 = 3D.
//
// usage: leiadisp-test colormode <n> | light <n> | limit <a> <b> | ping
#include <cstdio>
#include <cstdlib>
#include <cstring>

#include <android/hidl/base/1.0/IBase.h>
#include <hidl/HidlTransportSupport.h>
#include <hidl/ServiceManagement.h>
#include <hidl/Status.h>
#include <hwbinder/Parcel.h>

using android::sp;
using android::hardware::IBinder;
using android::hardware::Parcel;
using android::hidl::base::V1_0::IBase;

static const char* kDescriptor = "vendor.leia.hardware.leiadisp@1.0::ILeiadisp";

int main(int argc, char** argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: %s colormode <n> | light <n> | limit <a> <b> | ping\n", argv[0]);
        return 2;
    }
    sp<IBase> base = android::hardware::details::getRawServiceInternal(
            kDescriptor, "default", true /*retry*/, false /*getStub*/);
    if (base == nullptr) {
        fprintf(stderr, "ILeiadisp/default not found\n");
        return 1;
    }
    if (!strcmp(argv[1], "ping")) {
        auto r = base->ping();
        printf("ping: %s\n", r.isOk() ? "ok" : r.description().c_str());
        return r.isOk() ? 0 : 1;
    }
    sp<IBinder> binder = android::hardware::toBinder<IBase>(base);

    uint32_t code;
    Parcel data, reply;
    data.writeInterfaceToken(kDescriptor);
    if (!strcmp(argv[1], "colormode") && argc == 3) {
        code = 1;
        data.writeInt32(atoi(argv[2]));
    } else if (!strcmp(argv[1], "light") && argc == 3) {
        code = 2;
        data.writeInt32(atoi(argv[2]));
    } else if (!strcmp(argv[1], "limit") && argc == 4) {
        code = 3;
        data.writeInt32(atoi(argv[2]));
        data.writeInt32(atoi(argv[3]));
    } else {
        fprintf(stderr, "bad arguments\n");
        return 2;
    }

    android::status_t err = binder->transact(code, data, &reply);
    if (err != android::OK) {
        fprintf(stderr, "transact(%u) failed: %d\n", code, err);
        return 1;
    }
    android::hardware::Status status;
    err = android::hardware::readFromParcel(&status, reply);
    if (err != android::OK || !status.isOk()) {
        fprintf(stderr, "HAL returned error: %s\n", status.description().c_str());
        return 1;
    }
    int32_t ret = 0;
    reply.readInt32(&ret);
    printf("%s %s -> %d\n", argv[1], argv[2], ret);
    return 0;
}
