#include "vrobot_image.h"

#include <stdint.h>
#include <stdlib.h>

typedef enum {
    VROBOT_CHANNEL_BGRA,
    VROBOT_CHANNEL_RGBA,
    VROBOT_CHANNEL_RGB,
    VROBOT_CHANNEL_GRAY,
} VrobotChannelOrder;

typedef struct {
    int format;
    int bytes_per_pixel;
    VrobotChannelOrder order;
} VrobotImageFormat;

/* KWin returns the platform QImage format. Cover the formats it is known to
 * emit and reject the rest instead of guessing at the row layout. */
static const VrobotImageFormat image_formats[] = {
    { 4, 4, VROBOT_CHANNEL_BGRA },  /* QImage::Format_RGB32 */
    { 5, 4, VROBOT_CHANNEL_BGRA },  /* QImage::Format_ARGB32 */
    { 6, 4, VROBOT_CHANNEL_BGRA },  /* QImage::Format_ARGB32_Premultiplied */
    { 13, 3, VROBOT_CHANNEL_RGB },  /* QImage::Format_RGB888 */
    { 16, 4, VROBOT_CHANNEL_RGBA }, /* QImage::Format_RGBX8888 */
    { 17, 4, VROBOT_CHANNEL_RGBA }, /* QImage::Format_RGBA8888 */
    { 18, 4, VROBOT_CHANNEL_RGBA }, /* QImage::Format_RGBA8888_Premultiplied */
    { 24, 1, VROBOT_CHANNEL_GRAY }, /* QImage::Format_Grayscale8 */
};

static const VrobotImageFormat *find_format(int format)
{
    const size_t count = sizeof(image_formats) / sizeof(image_formats[0]);
    for (size_t index = 0; index < count; index++) {
        if (image_formats[index].format == format) {
            return &image_formats[index];
        }
    }
    return NULL;
}

VrobotImageStatus vrobot_image_to_rgba(int width, int height, int stride, int format,
                                       const unsigned char *pixels, unsigned char **out)
{
    if (!out) {
        return VROBOT_IMAGE_INVALID_SIZE;
    }
    *out = NULL;

    if (width <= 0 || height <= 0 || !pixels) {
        return VROBOT_IMAGE_INVALID_SIZE;
    }

    const VrobotImageFormat *info = find_format(format);
    if (!info) {
        return VROBOT_IMAGE_UNSUPPORTED_FORMAT;
    }

    const size_t source_width = (size_t)width;
    const size_t source_height = (size_t)height;
    if (stride <= 0 || (size_t)stride < source_width * (size_t)info->bytes_per_pixel) {
        return VROBOT_IMAGE_INVALID_STRIDE;
    }
    if (source_height > SIZE_MAX / source_width / 4) {
        return VROBOT_IMAGE_INVALID_SIZE;
    }

    const size_t length = source_width * source_height * 4;
    unsigned char *rgba = malloc(length);
    if (!rgba) {
        return VROBOT_IMAGE_OUT_OF_MEMORY;
    }

    for (int y = 0; y < height; y++) {
        const unsigned char *src = pixels + (size_t)y * (size_t)stride;
        unsigned char *dst = rgba + (size_t)y * source_width * 4;

        switch (info->order) {
        case VROBOT_CHANNEL_BGRA:
            for (int x = 0; x < width; x++) {
                dst[x * 4] = src[x * 4 + 2];
                dst[x * 4 + 1] = src[x * 4 + 1];
                dst[x * 4 + 2] = src[x * 4];
                dst[x * 4 + 3] = 255;
            }
            break;
        case VROBOT_CHANNEL_RGBA:
            for (int x = 0; x < width; x++) {
                dst[x * 4] = src[x * 4];
                dst[x * 4 + 1] = src[x * 4 + 1];
                dst[x * 4 + 2] = src[x * 4 + 2];
                dst[x * 4 + 3] = 255;
            }
            break;
        case VROBOT_CHANNEL_RGB:
            for (int x = 0; x < width; x++) {
                dst[x * 4] = src[x * 3];
                dst[x * 4 + 1] = src[x * 3 + 1];
                dst[x * 4 + 2] = src[x * 3 + 2];
                dst[x * 4 + 3] = 255;
            }
            break;
        case VROBOT_CHANNEL_GRAY:
            for (int x = 0; x < width; x++) {
                dst[x * 4] = src[x];
                dst[x * 4 + 1] = src[x];
                dst[x * 4 + 2] = src[x];
                dst[x * 4 + 3] = 255;
            }
            break;
        }
    }

    *out = rgba;
    return VROBOT_IMAGE_OK;
}
