/*
 * SPDX-License-Identifier: Apache-2.0
 *
 * RED's Android 9 blobs reserve room for the android::Parcel of that time on the stack.
 * The class has grown since, so its constructor would overwrite the stack. extract-files.py
 * points the blobs' calls at the functions below ("Parcel" -> "ParceX"): the reserved room
 * then only holds a pointer to a real Parcel.
 */

#include <IQService.h>
#include <binder/IBinder.h>
#include <binder/Parcel.h>

using android::IBinder;
using android::Parcel;
using android::sp;
using qService::IQService;

namespace {

struct BlobParcel {
    Parcel* real;
};

Parcel* real(const void* p) {
    return p ? static_cast<const BlobParcel*>(p)->real : nullptr;
}

// Unwraps the blob's parcels before they reach the real service
class QServiceWrapper : public IQService {
  public:
    explicit QServiceWrapper(const sp<IQService>& service) : mService(service) {}

    void connect(const sp<qClient::IQClient>& client) override { mService->connect(client); }
    void connect(const sp<qClient::IQHDMIClient>& client) override { mService->connect(client); }
    android::status_t dispatch(uint32_t command, const Parcel* in, Parcel* out) override {
        return mService->dispatch(command, real(in), real(out));
    }

  protected:
    IBinder* onAsBinder() override { return android::IInterface::asBinder(mService).get(); }

  private:
    const sp<IQService> mService;
};

}  // namespace

#if defined(__LP64__)
#define SIZE_T "m"
#else
#define SIZE_T "j"
#endif

extern "C" {

void parcel_ctor(void* p) __asm__("_ZN7android6ParceXC1Ev");
void parcel_ctor(void* p) {
    static_cast<BlobParcel*>(p)->real = new Parcel();
}

void parcel_dtor(void* p) __asm__("_ZN7android6ParceXD1Ev");
void parcel_dtor(void* p) {
    delete real(p);
}

size_t parcel_dataAvail(const void* p) __asm__("_ZNK7android6ParceX9dataAvailEv");
size_t parcel_dataAvail(const void* p) {
    return real(p)->dataAvail();
}

const void* parcel_readInplace(const void* p, size_t len)
        __asm__("_ZNK7android6ParceX11readInplaceE" SIZE_T);
const void* parcel_readInplace(const void* p, size_t len) {
    return real(p)->readInplace(len);
}

int32_t parcel_readInt32(const void* p) __asm__("_ZNK7android6ParceX9readInt32Ev");
int32_t parcel_readInt32(const void* p) {
    return real(p)->readInt32();
}

android::status_t parcel_writeInt32(void* p, int32_t val)
        __asm__("_ZN7android6ParceX10writeInt32Ei");
android::status_t parcel_writeInt32(void* p, int32_t val) {
    return real(p)->writeInt32(val);
}

android::status_t parcel_write(void* p, const void* data, size_t len)
        __asm__("_ZN7android6ParceX5writeEPKv" SIZE_T);
android::status_t parcel_write(void* p, const void* data, size_t len) {
    return real(p)->write(data, len);
}

}  // extern "C"

sp<IQService> qservice_asInterface(const sp<IBinder>& binder)
        __asm__("_ZN8qService9IQService11asInterfacXERKN7android2spINS1_7IBinderEEE");
sp<IQService> qservice_asInterface(const sp<IBinder>& binder) {
    sp<IQService> service = IQService::asInterface(binder);
    if (service == nullptr) return nullptr;
    return sp<QServiceWrapper>::make(service);
}
