#define _GNU_SOURCE

#include "vrobot_wayland.h"
#include "vrobot_internal.h"

#include <errno.h>
#include <gio/gunixfdlist.h>
#include <limits.h>
#include <poll.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#define VROBOT_KWIN_SERVICE "org.kde.KWin"
#define VROBOT_EIS_PATH "/org/kde/KWin/EIS/RemoteDesktop"
#define VROBOT_EIS_INTERFACE "org.kde.KWin.EIS.RemoteDesktop"

#define VROBOT_MOUSE_LEFT 0
#define VROBOT_MOUSE_RIGHT 1
#define VROBOT_MOUSE_MIDDLE 2

#define VROBOT_BTN_LEFT 0x110
#define VROBOT_BTN_RIGHT 0x111
#define VROBOT_BTN_MIDDLE 0x112

VrobotState vrobot_state;

void vrobot_set_error(const char *format, ...)
{
    va_list args;
    va_start(args, format);
    vsnprintf(vrobot_state.error, sizeof(vrobot_state.error), format, args);
    va_end(args);
}

void vrobot_clear_error(void)
{
    vrobot_state.error[0] = '\0';
}

const char *vrobot_linux_last_error(void)
{
    return vrobot_state.error;
}

int vrobot_ensure_bus(void)
{
    if (vrobot_state.bus) {
        return 0;
    }

    GError *error = NULL;
    vrobot_state.bus = g_bus_get_sync(G_BUS_TYPE_SESSION, NULL, &error);
    if (!vrobot_state.bus) {
        vrobot_set_error("cannot connect to the D-Bus session bus: %s",
                         error ? error->message : "unknown error");
        g_clear_error(&error);
        return -1;
    }
    return 0;
}

static void read_regions(struct ei_device *device)
{
    unsigned long best_area = 0;
    int min_x = INT_MAX;
    int min_y = INT_MAX;
    int max_x = INT_MIN;
    int max_y = INT_MIN;

    for (size_t index = 0;; index++) {
        struct ei_region *region = ei_device_get_region(device, index);
        if (!region) {
            break;
        }

        const int x = (int)ei_region_get_x(region);
        const int y = (int)ei_region_get_y(region);
        const int width = (int)ei_region_get_width(region);
        const int height = (int)ei_region_get_height(region);
        const unsigned long area = (unsigned long)width * (unsigned long)height;
        if (area > best_area) {
            best_area = area;
            vrobot_state.screen_width = width;
            vrobot_state.screen_height = height;
        }

        if (x < min_x) {
            min_x = x;
        }
        if (y < min_y) {
            min_y = y;
        }
        if (x + width > max_x) {
            max_x = x + width;
        }
        if (y + height > max_y) {
            max_y = y + height;
        }
    }

    if (max_x > min_x && max_y > min_y) {
        vrobot_state.workspace_x = min_x;
        vrobot_state.workspace_y = min_y;
        vrobot_state.workspace_width = max_x - min_x;
        vrobot_state.workspace_height = max_y - min_y;
    }
}

static void handle_event(struct ei_event *event)
{
    switch (ei_event_get_type(event)) {
    case EI_EVENT_SEAT_ADDED: {
        struct ei_seat *seat = ei_event_get_seat(event);
        ei_seat_bind_capabilities(seat, EI_DEVICE_CAP_POINTER_ABSOLUTE, EI_DEVICE_CAP_POINTER,
                                  EI_DEVICE_CAP_BUTTON, EI_DEVICE_CAP_SCROLL, NULL);
        break;
    }
    case EI_EVENT_DEVICE_ADDED: {
        struct ei_device *device = ei_event_get_device(event);
        if (ei_device_has_capability(device, EI_DEVICE_CAP_POINTER_ABSOLUTE)) {
            vrobot_state.pointer = device;
            read_regions(device);
        }
        break;
    }
    case EI_EVENT_DEVICE_RESUMED: {
        struct ei_device *device = ei_event_get_device(event);
        if (device == vrobot_state.pointer) {
            ei_device_start_emulating(device, ++vrobot_state.sequence);
            vrobot_state.pointer_ready = TRUE;
        }
        break;
    }
    case EI_EVENT_DEVICE_REMOVED: {
        struct ei_device *device = ei_event_get_device(event);
        if (device == vrobot_state.pointer) {
            vrobot_state.pointer = NULL;
            vrobot_state.pointer_ready = FALSE;
        }
        break;
    }
    case EI_EVENT_DISCONNECT:
        vrobot_state.pointer_ready = FALSE;
        vrobot_state.pointer = NULL;
        break;
    default:
        break;
    }
}

static void drain_events(void)
{
    struct ei_event *event;
    while ((event = ei_get_event(vrobot_state.ei))) {
        handle_event(event);
        ei_event_unref(event);
    }
}

static int ensure_pointer(void)
{
    if (vrobot_state.pointer_ready) {
        return 0;
    }
    if (vrobot_ensure_bus() < 0) {
        return -1;
    }

    GError *error = NULL;
    GUnixFDList *fd_list = NULL;
    GVariant *reply = g_dbus_connection_call_with_unix_fd_list_sync(
        vrobot_state.bus, VROBOT_KWIN_SERVICE, VROBOT_EIS_PATH, VROBOT_EIS_INTERFACE,
        "connectToEIS", g_variant_new("(i)", 2), G_VARIANT_TYPE("(hi)"), G_DBUS_CALL_FLAGS_NONE,
        5000, NULL, &fd_list, NULL, &error);
    if (!reply) {
        vrobot_set_error("cannot connect to KWin's EIS endpoint (KDE Plasma 6 Wayland is "
                         "required): %s",
                         error ? error->message : "unknown error");
        g_clear_error(&error);
        return -1;
    }

    gint32 handle = -1;
    gint32 cookie = 0;
    g_variant_get(reply, "(hi)", &handle, &cookie);
    (void)cookie;
    g_variant_unref(reply);

    if (!fd_list) {
        vrobot_set_error("KWin did not return an EIS file descriptor list");
        return -1;
    }

    const int fd = g_unix_fd_list_get(fd_list, handle, &error);
    g_object_unref(fd_list);
    if (fd < 0) {
        vrobot_set_error("KWin did not return a valid EIS file descriptor: %s",
                         error ? error->message : "unknown error");
        g_clear_error(&error);
        return -1;
    }

    vrobot_state.ei = ei_new_sender(NULL);
    if (!vrobot_state.ei) {
        close(fd);
        vrobot_set_error("cannot create a libei context");
        return -1;
    }
    ei_configure_name(vrobot_state.ei, "vrobot");

    if (ei_setup_backend_fd(vrobot_state.ei, fd) < 0) {
        vrobot_set_error("cannot initialize the libei backend");
        ei_unref(vrobot_state.ei);
        vrobot_state.ei = NULL;
        return -1;
    }

    const gint64 deadline = g_get_monotonic_time() + 5 * G_TIME_SPAN_SECOND;
    while (!vrobot_state.pointer_ready && g_get_monotonic_time() < deadline) {
        ei_dispatch(vrobot_state.ei);
        drain_events();
        if (vrobot_state.pointer_ready) {
            break;
        }

        struct pollfd poll_fd = {
            .fd = ei_get_fd(vrobot_state.ei),
            .events = POLLIN,
        };
        poll(&poll_fd, 1, 100);
    }

    if (!vrobot_state.pointer_ready) {
        vrobot_set_error("KWin did not provide an absolute pointer device");
        ei_unref(vrobot_state.ei);
        vrobot_state.ei = NULL;
        return -1;
    }
    return 0;
}

static void pump_pointer(void)
{
    if (!vrobot_state.ei) {
        return;
    }

    struct pollfd poll_fd = {
        .fd = ei_get_fd(vrobot_state.ei),
        .events = POLLIN,
    };
    if (poll(&poll_fd, 1, 0) > 0) {
        ei_dispatch(vrobot_state.ei);
        drain_events();
    }
}

int vrobot_linux_pointer_move(int x, int y)
{
    vrobot_clear_error();
    if (ensure_pointer() < 0) {
        return -1;
    }
    pump_pointer();
    if (!vrobot_state.pointer_ready || !vrobot_state.pointer) {
        vrobot_set_error("the KWin EIS pointer is no longer available");
        return -1;
    }

    ei_device_pointer_motion_absolute(vrobot_state.pointer, x, y);
    ei_device_frame(vrobot_state.pointer, ei_now(vrobot_state.ei));
    return 0;
}

int vrobot_linux_pointer_button(int button, int pressed)
{
    vrobot_clear_error();
    if (ensure_pointer() < 0) {
        return -1;
    }
    pump_pointer();
    if (!vrobot_state.pointer_ready || !vrobot_state.pointer) {
        vrobot_set_error("the KWin EIS pointer is no longer available");
        return -1;
    }

    uint32_t code;
    switch (button) {
    case VROBOT_MOUSE_LEFT:
        code = VROBOT_BTN_LEFT;
        break;
    case VROBOT_MOUSE_RIGHT:
        code = VROBOT_BTN_RIGHT;
        break;
    case VROBOT_MOUSE_MIDDLE:
        code = VROBOT_BTN_MIDDLE;
        break;
    default:
        vrobot_set_error("invalid mouse button");
        return -1;
    }

    ei_device_button_button(vrobot_state.pointer, code, pressed != 0);
    ei_device_frame(vrobot_state.pointer, ei_now(vrobot_state.ei));
    return 0;
}

int vrobot_linux_screen_size(int *width, int *height)
{
    vrobot_clear_error();
    if (vrobot_state.screen_width <= 0 || vrobot_state.screen_height <= 0) {
        if (ensure_pointer() < 0) {
            return -1;
        }
    }
    if (vrobot_state.screen_width <= 0 || vrobot_state.screen_height <= 0) {
        vrobot_set_error("KWin did not expose any output regions");
        return -1;
    }

    *width = vrobot_state.screen_width;
    *height = vrobot_state.screen_height;
    return 0;
}

int vrobot_linux_screen_bounds(int *x, int *y, int *width, int *height)
{
    vrobot_clear_error();
    if (vrobot_state.workspace_width <= 0 || vrobot_state.workspace_height <= 0) {
        if (ensure_pointer() < 0) {
            return -1;
        }
    }

    if (vrobot_state.workspace_width <= 0 || vrobot_state.workspace_height <= 0) {
        if (vrobot_state.screen_width <= 0 || vrobot_state.screen_height <= 0) {
            vrobot_set_error("KWin did not expose any output regions");
            return -1;
        }
        *x = 0;
        *y = 0;
        *width = vrobot_state.screen_width;
        *height = vrobot_state.screen_height;
        return 0;
    }

    *x = vrobot_state.workspace_x;
    *y = vrobot_state.workspace_y;
    *width = vrobot_state.workspace_width;
    *height = vrobot_state.workspace_height;
    return 0;
}
