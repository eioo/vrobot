#include "vrobot_internal.h"

#include <stdarg.h>
#include <stdio.h>

VrobotState vrobot_state;

void vrobot_set_error(const char *format, ...)
{
    va_list args;
    va_start(args, format);
    vsnprintf(vrobot_state.core.error, sizeof(vrobot_state.core.error), format, args);
    va_end(args);
}

void vrobot_clear_error(void)
{
    vrobot_state.core.error[0] = '\0';
}

const char *vrobot_linux_last_error(void)
{
    return vrobot_state.core.error;
}

int vrobot_ensure_bus(void)
{
    if (vrobot_state.core.bus) {
        return 0;
    }

    GError *error = NULL;
    vrobot_state.core.bus = g_bus_get_sync(G_BUS_TYPE_SESSION, NULL, &error);
    if (!vrobot_state.core.bus) {
        vrobot_set_error("cannot connect to the D-Bus session bus: %s",
                         error ? error->message : "unknown error");
        g_clear_error(&error);
        return -1;
    }
    return 0;
}

GVariant *vrobot_dbus_call(const char *service, const char *path, const char *interface,
                           const char *method, GVariant *parameters,
                           const GVariantType *reply_type, GDBusCallFlags flags,
                           int timeout_ms, GError **error)
{
    return g_dbus_connection_call_sync(vrobot_state.core.bus, service, path, interface, method,
                                       parameters, reply_type, flags, timeout_ms, NULL, error);
}

GVariant *vrobot_dbus_call_with_fd_list(const char *service, const char *path,
                                        const char *interface, const char *method,
                                        GVariant *parameters, const GVariantType *reply_type,
                                        GDBusCallFlags flags, int timeout_ms,
                                        GUnixFDList *fd_list, GUnixFDList **out_fd_list,
                                        GError **error)
{
    return g_dbus_connection_call_with_unix_fd_list_sync(
        vrobot_state.core.bus, service, path, interface, method, parameters, reply_type, flags,
        timeout_ms, fd_list, out_fd_list, NULL, error);
}
