#include "vrobot_wayland.h"
#include "vrobot_internal.h"

#include <errno.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>

void vrobot_keyboard_reset_xkb(void)
{
    if (vrobot_state.xkb.keymap) {
        xkb_keymap_unref(vrobot_state.xkb.keymap);
    }
    if (vrobot_state.xkb.context) {
        xkb_context_unref(vrobot_state.xkb.context);
    }
    vrobot_state.xkb.keymap = NULL;
    vrobot_state.xkb.context = NULL;
    vrobot_state.xkb.layout_valid = FALSE;
    vrobot_state.xkb.layout = 0;
}

int vrobot_linux_keyboard_key(int keycode, int pressed)
{
    vrobot_clear_error();
    if (keycode <= 0) {
        vrobot_set_error("invalid keyboard key code");
        return -1;
    }
    if (vrobot_eis_ensure_keyboard() < 0) {
        return -1;
    }
    vrobot_eis_pump();
    if (!vrobot_state.eis.keyboard_ready || !vrobot_state.eis.keyboard) {
        vrobot_set_error("the KWin EIS keyboard is no longer available");
        return -1;
    }

    ei_device_keyboard_key(vrobot_state.eis.keyboard, (uint32_t)keycode, pressed != 0);
    ei_device_frame(vrobot_state.eis.keyboard, vrobot_eis_now());
    return 0;
}

static void update_xkb_layout(void)
{
    vrobot_state.xkb.layout_valid = FALSE;
    vrobot_state.xkb.layout = 0;

    if (!vrobot_state.core.bus || !vrobot_state.xkb.keymap) {
        return;
    }

    GError *error = NULL;
    GVariant *reply = vrobot_dbus_call(
        "org.kde.keyboard", "/Layouts", "org.kde.KeyboardLayouts", "getLayout", NULL,
        G_VARIANT_TYPE("(u)"), G_DBUS_CALL_FLAGS_NONE, 1000, &error);
    if (!reply) {
        g_clear_error(&error);
        return;
    }

    guint32 layout = 0;
    g_variant_get(reply, "(u)", &layout);
    g_variant_unref(reply);
    if (layout < xkb_keymap_num_layouts(vrobot_state.xkb.keymap)) {
        vrobot_state.xkb.layout = (xkb_layout_index_t)layout;
        vrobot_state.xkb.layout_valid = TRUE;
    }
}

static int ensure_xkb_keymap(void)
{
    if (vrobot_state.xkb.keymap) {
        return 0;
    }
    if (!vrobot_state.eis.keyboard) {
        vrobot_set_error("the KWin EIS keyboard is not available");
        return -1;
    }

    struct ei_keymap *keymap = ei_device_keyboard_get_keymap(vrobot_state.eis.keyboard);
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

    vrobot_state.xkb.context = xkb_context_new(XKB_CONTEXT_NO_FLAGS);
    if (vrobot_state.xkb.context) {
        vrobot_state.xkb.keymap = xkb_keymap_new_from_buffer(
            vrobot_state.xkb.context, data, size, XKB_KEYMAP_FORMAT_TEXT_V1,
            XKB_KEYMAP_COMPILE_NO_FLAGS);
    }
    munmap(data, size);

    if (!vrobot_state.xkb.keymap) {
        vrobot_set_error("cannot parse the KWin EIS keyboard keymap");
        vrobot_keyboard_reset_xkb();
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
    case 0x7f:
        return XKB_KEY_Delete;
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

static int find_text_key(xkb_keysym_t keysym, xkb_keycode_t *key_out,
                         xkb_level_index_t *level_out)
{
    const xkb_keycode_t min_key = xkb_keymap_min_keycode(vrobot_state.xkb.keymap);
    const xkb_keycode_t max_key = xkb_keymap_max_keycode(vrobot_state.xkb.keymap);
    const xkb_layout_index_t layout_count = xkb_keymap_num_layouts(vrobot_state.xkb.keymap);
    const xkb_layout_index_t first_layout =
        vrobot_state.xkb.layout_valid ? vrobot_state.xkb.layout : 0;
    const xkb_layout_index_t last_layout =
        vrobot_state.xkb.layout_valid ? first_layout + 1 : layout_count;

    for (xkb_keycode_t key = min_key; key <= max_key; key++) {
        const xkb_layout_index_t layouts =
            xkb_keymap_num_layouts_for_key(vrobot_state.xkb.keymap, key);
        for (xkb_layout_index_t layout = first_layout; layout < last_layout && layout < layouts;
             layout++) {
            const xkb_level_index_t levels =
                xkb_keymap_num_levels_for_key(vrobot_state.xkb.keymap, key, layout);
            for (xkb_level_index_t level = 0; level < levels; level++) {
                /* Levels above level 3 need a fifth-level modifier, which this
                 * fallback does not inject. Skip them instead of typing a
                 * different character. */
                if (level > 3) {
                    continue;
                }
                const xkb_keysym_t *syms = NULL;
                const int count = xkb_keymap_key_get_syms_by_level(vrobot_state.xkb.keymap, key,
                                                                   layout, level, &syms);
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
            vrobot_set_error("the active keymap cannot type character U+%04X",
                             (unsigned int)codepoint);
            return -1;
        }

        const gboolean shift = level == 1 || level == 3;
        const gboolean altgr = level >= 2;
        /* xkbcommon keycodes are evdev keycodes plus the XKB offset of 8. */
        const uint32_t keycode = key >= 8 ? key - 8 : key;
        if (shift) {
            ei_device_keyboard_key(vrobot_state.eis.keyboard, 42, true);
        }
        if (altgr) {
            ei_device_keyboard_key(vrobot_state.eis.keyboard, 100, true);
        }
        ei_device_keyboard_key(vrobot_state.eis.keyboard, keycode, true);
        ei_device_keyboard_key(vrobot_state.eis.keyboard, keycode, false);
        if (altgr) {
            ei_device_keyboard_key(vrobot_state.eis.keyboard, 100, false);
        }
        if (shift) {
            ei_device_keyboard_key(vrobot_state.eis.keyboard, 42, false);
        }
        ei_device_frame(vrobot_state.eis.keyboard, vrobot_eis_now());
    }
    return 0;
}

static gboolean has_control_characters(const char *text)
{
    for (const char *next = text; *next;) {
        const gunichar codepoint = g_utf8_get_char(next);
        next = g_utf8_next_char(next);
        switch (codepoint) {
        case '\n':
        case '\r':
        case '\t':
        case '\b':
        case 0x1b:
        case 0x7f:
            return TRUE;
        default:
            break;
        }
    }
    return FALSE;
}

int vrobot_linux_keyboard_text(const char *text)
{
    vrobot_clear_error();
    if (!text || !*text) {
        return 0;
    }
    if (vrobot_eis_ensure_connected() < 0) {
        return -1;
    }
    vrobot_eis_pump();

    if (vrobot_state.eis.text_ready && vrobot_state.eis.text &&
        !has_control_characters(text)) {
        size_t remaining = strlen(text);
        while (remaining > 0) {
            /* ei_device_text_utf8_with_length() rejects chunks above 254 bytes. */
            size_t length = remaining > 254 ? 254 : remaining;
            while (length > 0 && length < remaining &&
                   ((unsigned char)text[length] & 0xc0) == 0x80) {
                length--;
            }
            if (length == 0) {
                length = remaining > 254 ? 254 : remaining;
            }
            ei_device_text_utf8_with_length(vrobot_state.eis.text, text, length);
            text += length;
            remaining -= length;
        }
        return 0;
    }

    /* Older KWin versions do not expose the EIS text capability, and control
     * characters need key events even when they do. Fall back to the keyboard
     * keymap, which also makes typing layout-aware. */
    if (vrobot_eis_ensure_keyboard() < 0) {
        return -1;
    }
    vrobot_eis_pump();
    if (!vrobot_state.eis.keyboard_ready || !vrobot_state.eis.keyboard) {
        vrobot_set_error("the KWin EIS keyboard is no longer available");
        return -1;
    }
    return type_text_with_keymap(text);
}
