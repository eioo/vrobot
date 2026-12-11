#ifndef VROBOT_IMAGE_H
#define VROBOT_IMAGE_H

#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef enum {
    VROBOT_IMAGE_OK = 0,
    VROBOT_IMAGE_INVALID_SIZE,
    VROBOT_IMAGE_INVALID_STRIDE,
    VROBOT_IMAGE_UNSUPPORTED_FORMAT,
    VROBOT_IMAGE_OUT_OF_MEMORY,
} VrobotImageStatus;

/*
 * Convert a KWin QImage buffer to tightly packed RGBA. The caller owns the
 * returned buffer and releases it with free().
 */
VrobotImageStatus vrobot_image_to_rgba(int width, int height, int stride, int format,
                                       const unsigned char *pixels, unsigned char **out);

#ifdef __cplusplus
}
#endif

#endif
