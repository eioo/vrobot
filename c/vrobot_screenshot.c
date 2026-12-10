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

static int read_fully(int fd, unsigned char *buffer, size_t length)
{
    size_t offset = 0;
    while (offset < length) {
        struct pollfd poll_fd = {
            .fd = fd,
            .events = POLLIN,
        };
        const int ready = poll(&poll_fd, 1, 5000);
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

int vrobot_linux_pixel_color(int x, int y, int *r, int *g, int *b)
{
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
        "CaptureArea", g_variant_new("(iiuu@a{sv}h)", x, y, 1u, 1u, options, handle),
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
    const guint32 width = dict_uint32(metadata, "width", 0);
    const guint32 height = dict_uint32(metadata, "height", 0);
    const guint32 stride = dict_uint32(metadata, "stride", 0);
    const guint32 format = dict_uint32(metadata, "format", 4);
    g_variant_unref(metadata);
    g_variant_unref(reply);

    if (width == 0 || height == 0 || stride == 0) {
        vrobot_set_error("KWin returned invalid screenshot metadata");
        close(pipe_fds[0]);
        return -1;
    }

    const size_t length = (size_t)stride * height;
    unsigned char *pixels = malloc(length);
    if (!pixels) {
        vrobot_set_error("out of memory while reading a KWin screenshot");
        close(pipe_fds[0]);
        return -1;
    }

    if (read_fully(pipe_fds[0], pixels, length) < 0) {
        free(pixels);
        close(pipe_fds[0]);
        return -1;
    }
    close(pipe_fds[0]);

    if (format == 13 || format == 14) {
        *r = pixels[0];
        *g = pixels[1];
        *b = pixels[2];
    } else {
        *b = pixels[0];
        *g = pixels[1];
        *r = pixels[2];
    }

    free(pixels);
    return 0;
}
