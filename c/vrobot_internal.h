#ifndef VROBOT_INTERNAL_H
#define VROBOT_INTERNAL_H

#include <gio/gio.h>
#include <libei.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <xkbcommon/xkbcommon.h>

typedef struct {
    GDBusConnection *bus;
    struct ei *ei;
    struct ei_device *pointer;
    struct ei_device *keyboard;
    struct ei_device *text;
    guint sequence;
    gboolean connected;
    gboolean pointer_ready;
    gboolean keyboard_ready;
    gboolean text_ready;
    struct xkb_context *xkb_context;
    struct xkb_keymap *xkb_keymap;
    gboolean xkb_layout_valid;
    xkb_layout_index_t xkb_layout;
    int screen_width;
    int screen_height;
    int workspace_x;
    int workspace_y;
    int workspace_width;
    int workspace_height;
    char error[512];
} VrobotState;

extern VrobotState vrobot_state;

void vrobot_set_error(const char *format, ...);
void vrobot_clear_error(void);
int vrobot_ensure_bus(void);

#endif
