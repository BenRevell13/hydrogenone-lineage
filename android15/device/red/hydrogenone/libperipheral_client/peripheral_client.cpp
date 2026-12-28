/*
 * SPDX-License-Identifier: Apache-2.0
 *
 * Small replacement for Qualcomm's libperipheral_client. RED's Android 9 build
 * keeps binder Parcels on its stack with the old size, which corrupts memory
 * with Android 15's libbinder. Instead of voting through pm-service, a client
 * holds the peripheral's subsystem device open, which keeps it powered up.
 */
#define LOG_TAG "libperipheral_client"

#include <errno.h>
#include <fcntl.h>
#include <log/log.h>
#include <string.h>
#include <unistd.h>

#include <mutex>
#include <new>
#include <string>

enum pm_event {
    EVENT_PERIPH_GOING_OFFLINE = 1,
    EVENT_PERIPH_IS_OFFLINE,
    EVENT_PERIPH_GOING_ONLINE,
    EVENT_PERIPH_IS_ONLINE,
};

typedef void (*pm_client_notifier)(void* client_data, pm_event event);

namespace {
constexpr int kSuccess = 0;
constexpr int kFailed = -1;

struct Client {
    std::string device;
    std::string name;
    std::mutex lock;
    int fd = -1;
};
}  // namespace

extern "C" {

int pm_client_register(pm_client_notifier, void*, const char* device, const char* name,
                       pm_event* state, void** handle) {
    if (!device || !name || !handle || strchr(device, '/')) return kFailed;
    auto* client = new (std::nothrow) Client;
    if (!client) return kFailed;
    client->device = device;
    client->name = name;
    if (state) *state = EVENT_PERIPH_IS_OFFLINE;
    *handle = client;
    return kSuccess;
}

int pm_client_connect(void* handle) {
    auto* client = static_cast<Client*>(handle);
    if (!client) return kFailed;
    std::lock_guard<std::mutex> guard(client->lock);
    if (client->fd >= 0) return kSuccess;
    const std::string path = "/dev/subsys_" + client->device;
    // Returns once the peripheral has started
    client->fd = TEMP_FAILURE_RETRY(open(path.c_str(), O_RDONLY | O_CLOEXEC));
    if (client->fd < 0) {
        ALOGE("%s: cannot start %s: %s", client->name.c_str(), path.c_str(), strerror(errno));
        return kFailed;
    }
    ALOGI("%s holds %s", client->name.c_str(), client->device.c_str());
    return kSuccess;
}

int pm_client_disconnect(void* handle) {
    auto* client = static_cast<Client*>(handle);
    if (!client) return kFailed;
    std::lock_guard<std::mutex> guard(client->lock);
    if (client->fd >= 0) {
        close(client->fd);
        client->fd = -1;
    }
    return kSuccess;
}

int pm_client_unregister(void* handle) {
    if (pm_client_disconnect(handle) != kSuccess) return kFailed;
    delete static_cast<Client*>(handle);
    return kSuccess;
}

int pm_client_event_acknowledge(void* handle, pm_event) {
    return handle ? kSuccess : kFailed;
}

}  // extern "C"
