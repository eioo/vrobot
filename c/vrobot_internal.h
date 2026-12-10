#ifndef VROBOT_INTERNAL_H
#define VROBOT_INTERNAL_H

#include <gio/gio.h>
#include <libei.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

typedef struct {
    GDBusConnection *bus;
    struct ei *ei;
    struct ei_device *pointer;
    guint sequence;
    gboolean pointer_ready;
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
