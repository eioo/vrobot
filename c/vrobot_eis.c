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
#include <sys/mman.h>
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

static void reset_xkb(void)
{
    if (vrobot_state.xkb_keymap) {
        xkb_keymap_unref(vrobot_state.xkb_keymap);
    }
    if (vrobot_state.xkb_context) {
        xkb_context_unref(vrobot_state.xkb_context);
    }
    vrobot_state.xkb_keymap = NULL;
    vrobot_state.xkb_context = NULL;
    vrobot_state.xkb_layout_valid = FALSE;
    vrobot_state.xkb_layout = 0;
}

static void reset_input(void)
{
    reset_xkb();
    if (vrobot_state.ei) {
        ei_unref(vrobot_state.ei);
    }
    vrobot_state.ei = NULL;
    vrobot_state.pointer = NULL;
    vrobot_state.keyboard = NULL;
    vrobot_state.text = NULL;
    vrobot_state.connected = FALSE;
    vrobot_state.pointer_ready = FALSE;
    vrobot_state.keyboard_ready = FALSE;
    vrobot_state.text_ready = FALSE;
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
            vrobot_state.pointer = device;
            read_regions(device);
        }
        if (ei_device_has_capability(device, EI_DEVICE_CAP_KEYBOARD)) {
            vrobot_state.keyboard = device;
        }
        if (ei_device_has_capability(device, EI_DEVICE_CAP_TEXT)) {
            vrobot_state.text = device;
        }
        break;
    }
    case EI_EVENT_DEVICE_RESUMED: {
        struct ei_device *device = ei_event_get_device(event);
        gboolean matched = FALSE;
        if (device == vrobot_state.pointer) {
            vrobot_state.pointer_ready = TRUE;
            matched = TRUE;
        }
        if (device == vrobot_state.keyboard) {
            vrobot_state.keyboard_ready = TRUE;
            matched = TRUE;
        }
        if (device == vrobot_state.text) {
            vrobot_state.text_ready = TRUE;
            matched = TRUE;
        }
        if (matched) {
            ei_device_start_emulating(device, ++vrobot_state.sequence);
        }
        break;
    }
    case EI_EVENT_DEVICE_REMOVED: {
        struct ei_device *device = ei_event_get_device(event);
        if (device == vrobot_state.pointer) {
            vrobot_state.pointer = NULL;
            vrobot_state.pointer_ready = FALSE;
        }
        if (device == vrobot_state.keyboard) {
            vrobot_state.keyboard = NULL;
            vrobot_state.keyboard_ready = FALSE;
            reset_xkb();
        }
        if (device == vrobot_state.text) {
            vrobot_state.text = NULL;
            vrobot_state.text_ready = FALSE;
        }
        break;
    }
    case EI_EVENT_DISCONNECT:
        vrobot_state.connected = FALSE;
        vrobot_state.pointer = NULL;
        vrobot_state.keyboard = NULL;
        vrobot_state.text = NULL;
        vrobot_state.pointer_ready = FALSE;
        vrobot_state.keyboard_ready = FALSE;
        vrobot_state.text_ready = FALSE;
        break;
    default:
        break;
    }
}

static void drain_events(void)
{
    struct ei_event *event;
    while (vrobot_state.ei && (event = ei_get_event(vrobot_state.ei))) {
        handle_event(event);
        ei_event_unref(event);
    }
}

static int ensure_ei(void)
{
    if (vrobot_state.ei && vrobot_state.connected) {
        return 0;
    }
    if (vrobot_state.ei) {
        reset_input();
    }
    if (vrobot_ensure_bus() < 0) {
        return -1;
    }

    GError *error = NULL;
    GUnixFDList *fd_list = NULL;
    GVariant *reply = g_dbus_connection_call_with_unix_fd_list_sync(
        vrobot_state.bus, VROBOT_KWIN_SERVICE, VROBOT_EIS_PATH, VROBOT_EIS_INTERFACE,
        "connectToEIS", g_variant_new("(i)", 3), G_VARIANT_TYPE("(hi)"), G_DBUS_CALL_FLAGS_NONE,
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
    vrobot_state.connected = TRUE;
    return 0;
}

static int wait_for(gboolean *ready, const char *description)
{
    if (*ready) {
        return 0;
    }

    const gint64 deadline = g_get_monotonic_time() + 5 * G_TIME_SPAN_SECOND;
    while (!*ready && g_get_monotonic_time() < deadline) {
        if (!vrobot_state.connected || !vrobot_state.ei) {
            vrobot_set_error("KWin disconnected the EIS session");
            return -1;
        }

        ei_dispatch(vrobot_state.ei);
        drain_events();
        if (*ready) {
            return 0;
        }

        struct pollfd poll_fd = {
            .fd = ei_get_fd(vrobot_state.ei),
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

static int ensure_pointer(void)
{
    if (ensure_ei() < 0) {
        return -1;
    }
    return wait_for(&vrobot_state.pointer_ready, "an absolute pointer device");
}

static int ensure_keyboard(void)
{
    if (ensure_ei() < 0) {
        return -1;
    }
    return wait_for(&vrobot_state.keyboard_ready, "a keyboard device");
}

static void pump_input(void)
{
    if (!vrobot_state.ei || !vrobot_state.connected) {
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
    pump_input();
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
    pump_input();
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

int vrobot_linux_keyboard_key(int keycode, int pressed)
{
    vrobot_clear_error();
    if (keycode <= 0) {
        vrobot_set_error("invalid keyboard key code");
        return -1;
    }
    if (ensure_keyboard() < 0) {
        return -1;
    }
    pump_input();
    if (!vrobot_state.keyboard_ready || !vrobot_state.keyboard) {
        vrobot_set_error("the KWin EIS keyboard is no longer available");
        return -1;
    }

    ei_device_keyboard_key(vrobot_state.keyboard, (uint32_t)keycode, pressed != 0);
    ei_device_frame(vrobot_state.keyboard, ei_now(vrobot_state.ei));
    return 0;
}

static void update_xkb_layout(void)
{
    vrobot_state.xkb_layout_valid = FALSE;
    vrobot_state.xkb_layout = 0;

    if (!vrobot_state.bus || !vrobot_state.xkb_keymap) {
        return;
    }

    GError *error = NULL;
    GVariant *reply = g_dbus_connection_call_sync(
        vrobot_state.bus, "org.kde.keyboard", "/Layouts", "org.kde.KeyboardLayouts",
        "getLayout", NULL, G_VARIANT_TYPE("(u)"), G_DBUS_CALL_FLAGS_NONE, 1000, NULL, &error);
    if (!reply) {
        g_clear_error(&error);
        return;
    }

    guint32 layout = 0;
    g_variant_get(reply, "(u)", &layout);
    g_variant_unref(reply);
    if (layout < xkb_keymap_num_layouts(vrobot_state.xkb_keymap)) {
        vrobot_state.xkb_layout = (xkb_layout_index_t)layout;
        vrobot_state.xkb_layout_valid = TRUE;
    }
}

static int ensure_xkb_keymap(void)
{
    if (vrobot_state.xkb_keymap) {
        return 0;
    }
    if (!vrobot_state.keyboard) {
        vrobot_set_error("the KWin EIS keyboard is not available");
        return -1;
    }

    struct ei_keymap *keymap = ei_device_keyboard_get_keymap(vrobot_state.keyboard);
    if (!keymap || ei_keymap_get_type(keymap) != EI_KEYMAP_TYPE_XKB) {
        vrobot_set_error("the KWin EIS keyboard did not provide an XKB keymap");
        return -1;
    }

    const size_t size = ei_keymap_get_size(keymap);
    const int fd = ei_keymap_get_fd(keymap);
    if (size == 0 || fd < 0) {
        vrobot_set_error("the KWin EIS keyboard keymap is empty");
        return -1;
    }

    void *data = mmap(NULL, size, PROT_READ, MAP_PRIVATE, fd, 0);
    if (data == MAP_FAILED) {
        vrobot_set_error("cannot map the KWin EIS keyboard keymap: %s", strerror(errno));
        return -1;
    }

    vrobot_state.xkb_context = xkb_context_new(XKB_CONTEXT_NO_FLAGS);
    if (vrobot_state.xkb_context) {
        vrobot_state.xkb_keymap = xkb_keymap_new_from_buffer(
            vrobot_state.xkb_context, data, size, XKB_KEYMAP_FORMAT_TEXT_V1, XKB_KEYMAP_COMPILE_NO_FLAGS);
    }
    munmap(data, size);

    if (!vrobot_state.xkb_keymap) {
        vrobot_set_error("cannot parse the KWin EIS keyboard keymap");
        reset_xkb();
        return -1;
    }
    update_xkb_layout();
    return 0;
}

static xkb_keysym_t text_keysym(gunichar codepoint)
{
    switch (codepoint) {
    case '\n':
    case '\r':
        return XKB_KEY_Return;
    case '\t':
        return XKB_KEY_Tab;
    case '\b':
        return XKB_KEY_BackSpace;
    case 0x1b:
        return XKB_KEY_Escape;
    default:
        break;
    }

    if (codepoint >= 0x20 && codepoint <= 0x7e) {
        return (xkb_keysym_t)codepoint;
    }
    if (codepoint >= 0xa0 && codepoint <= 0xff) {
        return (xkb_keysym_t)codepoint;
    }
    if (codepoint >= 0x100) {
        return (xkb_keysym_t)(0x01000000u | (uint32_t)codepoint);
    }
    return XKB_KEY_NoSymbol;
}

static int find_text_key(xkb_keysym_t keysym, xkb_keycode_t *key_out, xkb_level_index_t *level_out)
{
    const xkb_keycode_t min_key = xkb_keymap_min_keycode(vrobot_state.xkb_keymap);
    const xkb_keycode_t max_key = xkb_keymap_max_keycode(vrobot_state.xkb_keymap);
    const xkb_layout_index_t layout_count = xkb_keymap_num_layouts(vrobot_state.xkb_keymap);
    const xkb_layout_index_t first_layout = vrobot_state.xkb_layout_valid ? vrobot_state.xkb_layout : 0;
    const xkb_layout_index_t last_layout =
        vrobot_state.xkb_layout_valid ? first_layout + 1 : layout_count;

    for (xkb_keycode_t key = min_key; key <= max_key; key++) {
        const xkb_layout_index_t layouts =
            xkb_keymap_num_layouts_for_key(vrobot_state.xkb_keymap, key);
        for (xkb_layout_index_t layout = first_layout; layout < last_layout && layout < layouts;
             layout++) {
            const xkb_level_index_t levels =
                xkb_keymap_num_levels_for_key(vrobot_state.xkb_keymap, key, layout);
            for (xkb_level_index_t level = 0; level < levels; level++) {
                /* Levels above level 3 need a fifth-level modifier, which this
                 * fallback does not inject. Skip them instead of typing a
                 * different character. */
                if (level > 3) {
                    continue;
                }
                const xkb_keysym_t *syms = NULL;
                const int count =
                    xkb_keymap_key_get_syms_by_level(vrobot_state.xkb_keymap, key, layout, level, &syms);
                for (int index = 0; index < count; index++) {
                    if (syms[index] == keysym) {
                        *key_out = key;
                        *level_out = level;
                        return 0;
                    }
                }
            }
        }
    }
    return -1;
}

static int type_text_with_keymap(const char *text)
{
    if (ensure_xkb_keymap() < 0) {
        return -1;
    }
    update_xkb_layout();

    for (const char *next = text; *next;) {
        const gunichar codepoint = g_utf8_get_char(next);
        next = g_utf8_next_char(next);

        const xkb_keysym_t keysym = text_keysym(codepoint);
        if (keysym == XKB_KEY_NoSymbol) {
            vrobot_set_error("cannot type character U+%04X", (unsigned int)codepoint);
            return -1;
        }

        xkb_keycode_t key = 0;
        xkb_level_index_t level = 0;
        if (find_text_key(keysym, &key, &level) < 0) {
            vrobot_set_error("the active keymap cannot type character U+%04X", (unsigned int)codepoint);
            return -1;
        }

        const gboolean shift = level == 1 || level == 3;
        const gboolean altgr = level >= 2;
        /* xkbcommon keycodes are evdev keycodes plus the XKB offset of 8. */
        const uint32_t keycode = key >= 8 ? key - 8 : key;
        if (shift) {
            ei_device_keyboard_key(vrobot_state.keyboard, 42, true);
        }
        if (altgr) {
            ei_device_keyboard_key(vrobot_state.keyboard, 100, true);
        }
        ei_device_keyboard_key(vrobot_state.keyboard, keycode, true);
        ei_device_keyboard_key(vrobot_state.keyboard, keycode, false);
        if (altgr) {
            ei_device_keyboard_key(vrobot_state.keyboard, 100, false);
        }
        if (shift) {
            ei_device_keyboard_key(vrobot_state.keyboard, 42, false);
        }
        ei_device_frame(vrobot_state.keyboard, ei_now(vrobot_state.ei));
    }
    return 0;
}

int vrobot_linux_keyboard_text(const char *text)
{
    vrobot_clear_error();
    if (!text || !*text) {
        return 0;
    }
    if (ensure_ei() < 0) {
        return -1;
    }
    pump_input();

    if (vrobot_state.text_ready && vrobot_state.text) {
        size_t remaining = strlen(text);
        while (remaining > 0) {
            size_t length = remaining > 254 ? 254 : remaining;
            /* ei_device_text_utf8_with_length() rejects chunks above 254 bytes. */
            while (length > 0 && length < remaining && ((unsigned char)text[length] & 0xc0) == 0x80) {
                length--;
            }
            if (length == 0) {
                length = remaining > 254 ? 254 : remaining;
            }
            ei_device_text_utf8_with_length(vrobot_state.text, text, length);
            text += length;
            remaining -= length;
        }
        return 0;
    }

    /* Older KWin versions do not expose the EIS text capability. Fall back to
     * the keyboard keymap, which also makes typing layout-aware. */
    if (ensure_keyboard() < 0) {
        return -1;
    }
    pump_input();
    if (!vrobot_state.keyboard_ready || !vrobot_state.keyboard) {
        vrobot_set_error("the KWin EIS keyboard is no longer available");
        return -1;
    }
    return type_text_with_keymap(text);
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
