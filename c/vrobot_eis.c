#define _GNU_SOURCE

#include "vrobot_wayland.h"
#include "vrobot_internal.h"

#include <errno.h>
#include <poll.h>
#include <string.h>
#include <unistd.h>

static void reset_input(void)
{
    vrobot_keyboard_reset_xkb();
    if (vrobot_state.eis.ei) {
        ei_unref(vrobot_state.eis.ei);
    }
    vrobot_state.eis.ei = NULL;
    vrobot_state.eis.pointer = NULL;
    vrobot_state.eis.keyboard = NULL;
    vrobot_state.eis.text = NULL;
    vrobot_state.eis.connected = FALSE;
    vrobot_state.eis.pointer_ready = FALSE;
    vrobot_state.eis.keyboard_ready = FALSE;
    vrobot_state.eis.text_ready = FALSE;
}

static void clear_device(struct ei_device *device)
{
    if (device == vrobot_state.eis.pointer) {
        vrobot_state.eis.pointer = NULL;
        vrobot_state.eis.pointer_ready = FALSE;
    }
    if (device == vrobot_state.eis.keyboard) {
        vrobot_state.eis.keyboard = NULL;
        vrobot_state.eis.keyboard_ready = FALSE;
        vrobot_keyboard_reset_xkb();
    }
    if (device == vrobot_state.eis.text) {
        vrobot_state.eis.text = NULL;
        vrobot_state.eis.text_ready = FALSE;
    }
}

static void pause_device(struct ei_device *device)
{
    if (device == vrobot_state.eis.pointer) {
        vrobot_state.eis.pointer_ready = FALSE;
    }
    if (device == vrobot_state.eis.keyboard) {
        vrobot_state.eis.keyboard_ready = FALSE;
    }
    if (device == vrobot_state.eis.text) {
        vrobot_state.eis.text_ready = FALSE;
    }
}

static void handle_event(struct ei_event *event)
{
    switch (ei_event_get_type(event)) {
    case EI_EVENT_SEAT_ADDED: {
        struct ei_seat *seat = ei_event_get_seat(event);
        ei_seat_bind_capabilities(seat, EI_DEVICE_CAP_POINTER_ABSOLUTE, EI_DEVICE_CAP_POINTER,
                                  EI_DEVICE_CAP_BUTTON, EI_DEVICE_CAP_SCROLL, EI_DEVICE_CAP_KEYBOARD,
                                  EI_DEVICE_CAP_TEXT, NULL);
        break;
    }
    case EI_EVENT_DEVICE_ADDED: {
        struct ei_device *device = ei_event_get_device(event);
        if (ei_device_has_capability(device, EI_DEVICE_CAP_POINTER_ABSOLUTE)) {
            vrobot_state.eis.pointer = device;
            vrobot_screen_read_regions(device);
        }
        if (ei_device_has_capability(device, EI_DEVICE_CAP_KEYBOARD)) {
            vrobot_state.eis.keyboard = device;
        }
        if (ei_device_has_capability(device, EI_DEVICE_CAP_TEXT)) {
            vrobot_state.eis.text = device;
        }
        break;
    }
    case EI_EVENT_DEVICE_RESUMED: {
        struct ei_device *device = ei_event_get_device(event);
        gboolean matched = FALSE;
        if (device == vrobot_state.eis.pointer) {
            vrobot_state.eis.pointer_ready = TRUE;
            matched = TRUE;
        }
        if (device == vrobot_state.eis.keyboard) {
            vrobot_state.eis.keyboard_ready = TRUE;
            matched = TRUE;
        }
        if (device == vrobot_state.eis.text) {
            vrobot_state.eis.text_ready = TRUE;
            matched = TRUE;
        }
        if (matched) {
            ei_device_start_emulating(device, ++vrobot_state.eis.sequence);
        }
        break;
    }
    case EI_EVENT_DEVICE_PAUSED: {
        /* The EIS server discards events until the next resume, so the device
         * must not be treated as ready while it is paused. */
        pause_device(ei_event_get_device(event));
        break;
    }
    case EI_EVENT_DEVICE_REMOVED: {
        clear_device(ei_event_get_device(event));
        break;
    }
    case EI_EVENT_DISCONNECT:
        /* Do not unref the context while an event from it is being handled;
         * ensure_ei() tears it down on the next call. */
        vrobot_state.eis.connected = FALSE;
        vrobot_state.eis.pointer = NULL;
        vrobot_state.eis.keyboard = NULL;
        vrobot_state.eis.text = NULL;
        vrobot_state.eis.pointer_ready = FALSE;
        vrobot_state.eis.keyboard_ready = FALSE;
        vrobot_state.eis.text_ready = FALSE;
        vrobot_keyboard_reset_xkb();
        break;
    default:
        break;
    }
}

static void drain_events(void)
{
    struct ei_event *event;
    while (vrobot_state.eis.ei && (event = ei_get_event(vrobot_state.eis.ei))) {
        handle_event(event);
        ei_event_unref(event);
    }
}

static int ensure_ei(void)
{
    if (vrobot_state.eis.ei && vrobot_state.eis.connected) {
        return 0;
    }
    if (vrobot_state.eis.ei) {
        reset_input();
    }
    if (vrobot_ensure_bus() < 0) {
        return -1;
    }

    GError *error = NULL;
    GUnixFDList *fd_list = NULL;
    GVariant *reply = vrobot_dbus_call_with_fd_list(
        VROBOT_KWIN_SERVICE, VROBOT_EIS_PATH, VROBOT_EIS_INTERFACE, "connectToEIS",
        g_variant_new("(i)", 3), G_VARIANT_TYPE("(hi)"), G_DBUS_CALL_FLAGS_NONE, 5000, NULL,
        &fd_list, &error);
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

    vrobot_state.eis.ei = ei_new_sender(NULL);
    if (!vrobot_state.eis.ei) {
        close(fd);
        vrobot_set_error("cannot create a libei context");
        return -1;
    }
    ei_configure_name(vrobot_state.eis.ei, "vrobot");

    if (ei_setup_backend_fd(vrobot_state.eis.ei, fd) < 0) {
        vrobot_set_error("cannot initialize the libei backend");
        ei_unref(vrobot_state.eis.ei);
        vrobot_state.eis.ei = NULL;
        return -1;
    }
    vrobot_state.eis.connected = TRUE;
    return 0;
}

static int wait_for(gboolean *ready, const char *description)
{
    if (*ready) {
        return 0;
    }

    const gint64 deadline = g_get_monotonic_time() + 5 * G_TIME_SPAN_SECOND;
    while (!*ready && g_get_monotonic_time() < deadline) {
        if (!vrobot_state.eis.connected || !vrobot_state.eis.ei) {
            vrobot_set_error("KWin disconnected the EIS session");
            return -1;
        }

        ei_dispatch(vrobot_state.eis.ei);
        drain_events();
        if (*ready) {
            return 0;
        }

        struct pollfd poll_fd = {
            .fd = ei_get_fd(vrobot_state.eis.ei),
            .events = POLLIN,
        };
        if (poll(&poll_fd, 1, 100) < 0 && errno != EINTR) {
            vrobot_set_error("cannot poll the KWin EIS connection: %s", strerror(errno));
            return -1;
        }
    }

    if (!*ready) {
        vrobot_set_error("KWin did not provide %s", description);
        return -1;
    }
    return 0;
}

int vrobot_eis_ensure_connected(void)
{
    return ensure_ei();
}

int vrobot_eis_ensure_pointer(void)
{
    if (ensure_ei() < 0) {
        return -1;
    }
    return wait_for(&vrobot_state.eis.pointer_ready, "an absolute pointer device");
}

int vrobot_eis_ensure_keyboard(void)
{
    if (ensure_ei() < 0) {
        return -1;
    }
    return wait_for(&vrobot_state.eis.keyboard_ready, "a keyboard device");
}

void vrobot_eis_pump(void)
{
    if (!vrobot_state.eis.ei || !vrobot_state.eis.connected) {
        return;
    }

    struct pollfd poll_fd = {
        .fd = ei_get_fd(vrobot_state.eis.ei),
        .events = POLLIN,
    };
    if (poll(&poll_fd, 1, 0) > 0) {
        ei_dispatch(vrobot_state.eis.ei);
        drain_events();
    }
}

uint64_t vrobot_eis_now(void)
{
    if (!vrobot_state.eis.ei) {
        return 0;
    }
    return ei_now(vrobot_state.eis.ei);
}
