#define _GNU_SOURCE

#include "vrobot_wayland.h"
#include "vrobot_internal.h"

#include <errno.h>
#include <fcntl.h>
#include <gio/gio.h>
#include <gio/gunixfdlist.h>
#include <poll.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#define VROBOT_KWIN_SERVICE "org.kde.KWin"
#define VROBOT_SCREENSHOT_PATH "/org/kde/KWin/ScreenShot2"
#define VROBOT_SCREENSHOT_INTERFACE "org.kde.KWin.ScreenShot2"

typedef struct {
    unsigned char *pixels;
    int width;
    int height;
    int stride;
    int format;
    double scale;
} VrobotCapture;

static guint32 dict_uint32(GVariant *dict, const char *key, guint32 fallback)
{
    GVariant *value = g_variant_lookup_value(dict, key, G_VARIANT_TYPE_UINT32);
    if (!value) {
        return fallback;
    }
    const guint32 result = g_variant_get_uint32(value);
    g_variant_unref(value);
    return result;
}

static double dict_double(GVariant *dict, const char *key, double fallback)
{
    GVariant *value = g_variant_lookup_value(dict, key, G_VARIANT_TYPE_DOUBLE);
    if (!value) {
        return fallback;
    }
    const double result = g_variant_get_double(value);
    g_variant_unref(value);
    return result;
}

static int read_fully(int fd, unsigned char *buffer, size_t length)
{
    size_t offset = 0;
    while (offset < length) {
        struct pollfd poll_fd = {
            .fd = fd,
            .events = POLLIN,
        };
        const int ready = poll(&poll_fd, 1, 5000);
        if (ready < 0 && errno == EINTR) {
            continue;
        }
        if (ready <= 0) {
            vrobot_set_error("timed out while reading a KWin screenshot");
            return -1;
        }

        const ssize_t count = read(fd, buffer + offset, length - offset);
        if (count < 0) {
            if (errno == EINTR) {
                continue;
            }
            vrobot_set_error("cannot read a KWin screenshot: %s", strerror(errno));
            return -1;
        }
        if (count == 0) {
            vrobot_set_error("KWin returned an incomplete screenshot");
            return -1;
        }
        offset += (size_t)count;
    }
    return 0;
}

/*
 * CaptureArea returns a QImage in a platform pixel format. Most formats are
 * 32-bit BGRA; RGB888 and RGBA8888 are also common.
 */
static int capture_area_raw(int x, int y, int width, int height, VrobotCapture *capture)
{
    memset(capture, 0, sizeof(*capture));
    vrobot_clear_error();
    if (vrobot_ensure_bus() < 0) {
        return -1;
    }

    int pipe_fds[2];
    if (pipe2(pipe_fds, O_CLOEXEC) < 0) {
        vrobot_set_error("cannot create a screenshot pipe: %s", strerror(errno));
        return -1;
    }

    GUnixFDList *fd_list = g_unix_fd_list_new();
    GError *error = NULL;
    const int handle = g_unix_fd_list_append(fd_list, pipe_fds[1], &error);
    if (handle < 0) {
        vrobot_set_error("cannot pass the screenshot pipe to KWin: %s",
                         error ? error->message : "unknown error");
        g_clear_error(&error);
        g_object_unref(fd_list);
        close(pipe_fds[0]);
        close(pipe_fds[1]);
        return -1;
    }

    GVariant *options = g_variant_new_array(G_VARIANT_TYPE("{sv}"), NULL, 0);
    GVariant *reply = g_dbus_connection_call_with_unix_fd_list_sync(
        vrobot_state.bus, VROBOT_KWIN_SERVICE, VROBOT_SCREENSHOT_PATH, VROBOT_SCREENSHOT_INTERFACE,
        "CaptureArea", g_variant_new("(iiuu@a{sv}h)", x, y, (guint32)width, (guint32)height,
                                     options, handle),
        G_VARIANT_TYPE("(a{sv})"), G_DBUS_CALL_FLAGS_NONE, 10000, fd_list, NULL, NULL, &error);
    g_object_unref(fd_list);
    close(pipe_fds[1]);

    if (!reply) {
        if (error && strstr(error->message, "NoAuthorized")) {
            vrobot_set_error("KWin does not allow this executable to take screenshots; install a "
                             ".desktop file with Exec pointing to this executable and "
                             "X-KDE-DBUS-Restricted-Interfaces=org.kde.KWin.ScreenShot2");
        } else {
            vrobot_set_error("cannot take a KWin screenshot: %s",
                             error ? error->message : "unknown error");
        }
        g_clear_error(&error);
        close(pipe_fds[0]);
        return -1;
    }

    GVariant *metadata = g_variant_get_child_value(reply, 0);
    capture->width = (int)dict_uint32(metadata, "width", 0);
    capture->height = (int)dict_uint32(metadata, "height", 0);
    capture->stride = (int)dict_uint32(metadata, "stride", 0);
    capture->format = (int)dict_uint32(metadata, "format", 4);
    capture->scale = dict_double(metadata, "scale", 1.0);
    g_variant_unref(metadata);
    g_variant_unref(reply);

    if (capture->width <= 0 || capture->height <= 0 || capture->stride <= 0) {
        vrobot_set_error("KWin returned invalid screenshot metadata");
        close(pipe_fds[0]);
        return -1;
    }

    const size_t length = (size_t)capture->stride * (size_t)capture->height;
    capture->pixels = malloc(length);
    if (!capture->pixels) {
        vrobot_set_error("out of memory while reading a KWin screenshot");
        close(pipe_fds[0]);
        return -1;
    }

    if (read_fully(pipe_fds[0], capture->pixels, length) < 0) {
        free(capture->pixels);
        capture->pixels = NULL;
        close(pipe_fds[0]);
        return -1;
    }
    close(pipe_fds[0]);
    return 0;
}

static unsigned char *capture_to_rgba(const VrobotCapture *capture)
{
    const size_t length = (size_t)capture->width * (size_t)capture->height * 4;
    unsigned char *rgba = malloc(length);
    if (!rgba) {
        vrobot_set_error("out of memory while converting a KWin screenshot");
        return NULL;
    }

    for (int y = 0; y < capture->height; y++) {
        const unsigned char *src = capture->pixels + (size_t)y * (size_t)capture->stride;
        unsigned char *dst = rgba + (size_t)y * (size_t)capture->width * 4;

        switch (capture->format) {
        case 13: /* QImage::Format_RGB888 */
            for (int x = 0; x < capture->width; x++) {
                dst[x * 4] = src[x * 3];
                dst[x * 4 + 1] = src[x * 3 + 1];
                dst[x * 4 + 2] = src[x * 3 + 2];
                dst[x * 4 + 3] = 255;
            }
            break;
        case 16: /* QImage::Format_RGBX8888 */
        case 17: /* QImage::Format_RGBA8888 */
        case 18: /* QImage::Format_RGBA8888_Premultiplied */
            memcpy(dst, src, (size_t)capture->width * 4);
            for (int x = 0; x < capture->width; x++) {
                dst[x * 4 + 3] = 255;
            }
            break;
        case 24: /* QImage::Format_Grayscale8 */
            for (int x = 0; x < capture->width; x++) {
                dst[x * 4] = src[x];
                dst[x * 4 + 1] = src[x];
                dst[x * 4 + 2] = src[x];
                dst[x * 4 + 3] = 255;
            }
            break;
        default: /* 32-bit BGRA, including Format_RGB32 and Format_ARGB32 */
            for (int x = 0; x < capture->width; x++) {
                dst[x * 4] = src[x * 4 + 2];
                dst[x * 4 + 1] = src[x * 4 + 1];
                dst[x * 4 + 2] = src[x * 4];
                dst[x * 4 + 3] = 255;
            }
            break;
        }
    }
    return rgba;
}

unsigned char *vrobot_linux_capture_area(int x, int y, int width, int height,
                                         int *out_width, int *out_height, double *out_scale)
{
    if (width <= 0 || height <= 0) {
        vrobot_set_error("screenshot area must have a positive size");
        return NULL;
    }

    VrobotCapture capture;
    if (capture_area_raw(x, y, width, height, &capture) < 0) {
        return NULL;
    }

    unsigned char *rgba = capture_to_rgba(&capture);
    const int captured_width = capture.width;
    const int captured_height = capture.height;
    const double scale = capture.scale;
    free(capture.pixels);
    if (!rgba) {
        return NULL;
    }

    *out_width = captured_width;
    *out_height = captured_height;
    *out_scale = scale > 0 ? scale : 1.0;
    return rgba;
}

void vrobot_linux_capture_free(unsigned char *pixels)
{
    free(pixels);
}

int vrobot_linux_pixel_color(int x, int y, int *r, int *g, int *b)
{
    int width = 0;
    int height = 0;
    double scale = 1.0;
    unsigned char *pixels = vrobot_linux_capture_area(x, y, 1, 1, &width, &height, &scale);
    if (!pixels) {
        return -1;
    }

    *r = pixels[0];
    *g = pixels[1];
    *b = pixels[2];
    vrobot_linux_capture_free(pixels);
    return 0;
}
