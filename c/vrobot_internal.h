#ifndef VROBOT_INTERNAL_H
#define VROBOT_INTERNAL_H

#include <gio/gio.h>
#include <gio/gunixfdlist.h>
#include <libei.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <xkbcommon/xkbcommon.h>

#define VROBOT_KWIN_SERVICE "org.kde.KWin"
#define VROBOT_EIS_PATH "/org/kde/KWin/EIS/RemoteDesktop"
#define VROBOT_EIS_INTERFACE "org.kde.KWin.EIS.RemoteDesktop"
#define VROBOT_SCREENSHOT_PATH "/org/kde/KWin/ScreenShot2"
#define VROBOT_SCREENSHOT_INTERFACE "org.kde.KWin.ScreenShot2"
#define VROBOT_SCRIPTING_PATH "/Scripting"
#define VROBOT_SCRIPTING_INTERFACE "org.kde.kwin.Scripting"

typedef struct {
    GDBusConnection *bus;
    char error[512];
} VrobotCore;

typedef struct {
    struct ei *ei;
    struct ei_device *pointer;
    struct ei_device *keyboard;
    struct ei_device *text;
    guint sequence;
    gboolean connected;
    gboolean pointer_ready;
    gboolean keyboard_ready;
    gboolean text_ready;
} VrobotEis;

typedef struct {
    struct xkb_context *context;
    struct xkb_keymap *keymap;
    gboolean layout_valid;
    xkb_layout_index_t layout;
} VrobotXkb;

typedef struct {
    int width;
    int height;
    int workspace_x;
    int workspace_y;
    int workspace_width;
    int workspace_height;
} VrobotScreen;

typedef struct {
    VrobotCore core;
    VrobotEis eis;
    VrobotXkb xkb;
    VrobotScreen screen;
} VrobotState;

extern VrobotState vrobot_state;

void vrobot_set_error(const char *format, ...);
void vrobot_clear_error(void);
const char *vrobot_linux_last_error(void);

int vrobot_ensure_bus(void);
GVariant *vrobot_dbus_call(const char *service, const char *path, const char *interface,
                           const char *method, GVariant *parameters,
                           const GVariantType *reply_type, GDBusCallFlags flags,
                           int timeout_ms, GError **error);
GVariant *vrobot_dbus_call_with_fd_list(const char *service, const char *path,
                                        const char *interface, const char *method,
                                        GVariant *parameters, const GVariantType *reply_type,
                                        GDBusCallFlags flags, int timeout_ms,
                                        GUnixFDList *fd_list, GUnixFDList **out_fd_list,
                                        GError **error);

/* EIS lifecycle, shared with the pointer, keyboard, and screen modules. */
int vrobot_eis_ensure_connected(void);
int vrobot_eis_ensure_pointer(void);
int vrobot_eis_ensure_keyboard(void);
void vrobot_eis_pump(void);
uint64_t vrobot_eis_now(void);

/* Screen regions, fed from EIS device events. */
void vrobot_screen_read_regions(struct ei_device *device);

/* Drop XKB state when the keyboard device is removed. */
void vrobot_keyboard_reset_xkb(void);

#endif
