/*
 * SPDX-FileCopyrightText: The LineageOS Project
 * SPDX-License-Identifier: Apache-2.0
 */

/*
 * RED's ArcSoft camera libraries read image rows eight pixels at a time and may read a few bytes
 * past the end of the last row. Android now places large allocations directly before an
 * inaccessible page, so that crashes the camera service (low light photos with the front camera).
 * libmpbase.so, which allocates memory for these libraries, calls these functions instead of
 * malloc and realloc; see extract-files.py. The memory is released with free as usual.
 */

#include <stdint.h>
#include <stdlib.h>

#define PADDING 64

static size_t padded(size_t size) {
    return size > SIZE_MAX - PADDING ? SIZE_MAX : size + PADDING;
}

__attribute__((visibility("default"))) void* mallo2(size_t size) {
    return malloc(padded(size));
}

__attribute__((visibility("default"))) void* reallo2(void* ptr, size_t size) {
    if (ptr != NULL && size == 0) {
        return realloc(ptr, 0);
    }
    return realloc(ptr, padded(size));
}
