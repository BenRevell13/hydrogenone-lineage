// Stub for libprocessgroup's SetTaskProfiles(), referenced by the statically
// linked Android 11 libutils (Threads.cpp, only for thread scheduling
// profiles). The real implementation needs Android 11 task_profiles.json and
// libcgrouprc, which the stock Pie vendor environment cannot provide. This HAL
// never relies on scheduling profiles, so treat the request as a no-op.
#include <string>
#include <vector>

extern "C" bool SetTaskProfiles(int /*tid*/, const std::vector<std::string>& /*profiles*/,
                                bool /*use_fd_cache*/) {
    return true;
}
