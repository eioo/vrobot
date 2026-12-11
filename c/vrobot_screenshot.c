#define _GNU_SOURCE

#include "vrobot_wayland.h"
#include "vrobot_image.h"
#include "vrobot_internal.h"

#include <errno.h>
#include <fcntl.h>
#include <gio/gio.h>
#include <gio/gunixfdlist.h>
#include <poll.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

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
        if (ready < 0) {
            if (errno == EINTR) {
                continue;
            }
            vrobot_set_error("cannot poll a KWin screenshot: %s", strerror(errno));
            return -1;
        }
        if (ready == 0) {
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

static void set_screenshot_error(GError *error)
{
    gboolean unauthorized = FALSE;
    if (error && g_dbus_error_is_remote_error(error)) {
        gchar *remote = g_dbus_error_get_remote_error(error);
        unauthorized = remote && g_str_has_suffix(remote, "NoAuthorized");
        g_free(remote);
    }

    if (unauthorized) {
        vrobot_set_error("KWin does not allow this executable to take screenshots; install a "
                         ".desktop file with Exec pointing to this executable and "
                         "X-KDE-DBUS-Restricted-Interfaces=org.kde.KWin.ScreenShot2");
    } else {
        vrobot_set_error("cannot take a KWin screenshot: %s",
                         error ? error->message : "unknown error");
    }
    g_clear_error(&error);
}

static const char *image_status_message(VrobotImageStatus status)
{
    switch (status) {
    case VROBOT_IMAGE_UNSUPPORTED_FORMAT:
        return "unsupported image format";
    case VROBOT_IMAGE_INVALID_STRIDE:
        return "invalid image stride";
    case VROBOT_IMAGE_INVALID_SIZE:
        return "invalid image size";
    case VROBOT_IMAGE_OUT_OF_MEMORY:
        return "out of memory";
    case VROBOT_IMAGE_OK:
        break;
    }
    return "unknown error";
}

/*
 * CaptureArea returns a QImage in a platform pixel format. KWin usually emits
 * 32-bit BGRA, but RGB888, RGBX8888, RGBA8888, and Grayscale8 are also possible.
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
    GVariant *reply = vrobot_dbus_call_with_fd_list(
        VROBOT_KWIN_SERVICE, VROBOT_SCREENSHOT_PATH, VROBOT_SCREENSHOT_INTERFACE, "CaptureArea",
        g_variant_new("(iiuu@a{sv}h)", x, y, (guint32)width, (guint32)height, options, handle),
        G_VARIANT_TYPE("(a{sv})"), G_DBUS_CALL_FLAGS_NONE, 10000, fd_list, NULL, &error);
    g_object_unref(fd_list);
    close(pipe_fds[1]);

    if (!reply) {
        set_screenshot_error(error);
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

    const size_t stride = (size_t)capture->stride;
    const size_t rows = (size_t)capture->height;
    if (rows > SIZE_MAX / stride) {
        vrobot_set_error("KWin returned an oversized screenshot");
        close(pipe_fds[0]);
        return -1;
    }
    const size_t length = stride * rows;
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

    unsigned char *rgba = NULL;
    const VrobotImageStatus status = vrobot_image_to_rgba(
        capture.width, capture.height, capture.stride, capture.format, capture.pixels, &rgba);
    const int captured_width = capture.width;
    const int captured_height = capture.height;
    const double scale = capture.scale;
    const int format = capture.format;
    const int stride = capture.stride;
    free(capture.pixels);

    if (status != VROBOT_IMAGE_OK) {
        vrobot_set_error("cannot decode a KWin screenshot (format %d, stride %d): %s", format,
                         stride, image_status_message(status));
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
