#define _GNU_SOURCE

#include "vrobot_wayland.h"
#include "vrobot_internal.h"

#include <gio/gio.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>

#define VROBOT_KWIN_SERVICE "org.kde.KWin"
#define VROBOT_SCRIPTING_PATH "/Scripting"
#define VROBOT_SCRIPTING_INTERFACE "org.kde.kwin.Scripting"

static guint cursor_name_counter;
static int cursor_x;
static int cursor_y;
static gboolean cursor_ready;

static void cursor_report(GDBusConnection *connection, const gchar *sender, const gchar *object_path,
                          const gchar *interface_name, const gchar *method_name, GVariant *parameters,
                          GDBusMethodInvocation *invocation, gpointer user_data)
{
    const char *text = NULL;
    g_variant_get(parameters, "(&s)", &text);
    if (sscanf(text, "%d %d", &cursor_x, &cursor_y) == 2) {
        cursor_ready = TRUE;
    }
    g_dbus_method_invocation_return_value(invocation, NULL);
}

static const GDBusInterfaceVTable cursor_vtable = {
    .method_call = cursor_report,
};

static void call_and_unref(const char *service, const char *path, const char *interface,
                           const char *method, GVariant *parameters, const GVariantType *reply_type)
{
    GVariant *reply = g_dbus_connection_call_sync(vrobot_state.bus, service, path, interface,
                                                  method, parameters, reply_type,
                                                  G_DBUS_CALL_FLAGS_NONE, 5000, NULL, NULL);
    if (reply) {
        g_variant_unref(reply);
    }
}

static int run_cursor_script(const char *name, const char *path, const char *xml,
                             const char *script_path)
{
    GError *error = NULL;
    GDBusNodeInfo *node = g_dbus_node_info_new_for_xml(xml, &error);
    if (!node) {
        vrobot_set_error("cannot build the cursor D-Bus interface: %s",
                         error ? error->message : "unknown error");
        g_clear_error(&error);
        return -1;
    }

    const guint registration = g_dbus_connection_register_object(
        vrobot_state.bus, path, node->interfaces[0], &cursor_vtable, NULL, NULL, &error);
    if (registration == 0) {
        vrobot_set_error("cannot register the cursor D-Bus object: %s",
                         error ? error->message : "unknown error");
        g_clear_error(&error);
        g_dbus_node_info_unref(node);
        return -1;
    }

    GVariant *reply = g_dbus_connection_call_sync(
        vrobot_state.bus, "org.freedesktop.DBus", "/org/freedesktop/DBus",
        "org.freedesktop.DBus", "RequestName", g_variant_new("(su)", name, 4u),
        G_VARIANT_TYPE("(u)"), G_DBUS_CALL_FLAGS_NONE, 5000, NULL, &error);
    guint32 request_result = 0;
    if (reply) {
        g_variant_get(reply, "(u)", &request_result);
        g_variant_unref(reply);
    }
    if (request_result != 1) {
        vrobot_set_error("cannot own the cursor D-Bus name: %s",
                         error ? error->message : "name is already taken");
        g_clear_error(&error);
        g_dbus_connection_unregister_object(vrobot_state.bus, registration);
        g_dbus_node_info_unref(node);
        return -1;
    }

    int result = -1;
    gchar *plugin = g_strdup_printf("vrobot-cursor-%d-%u", getpid(), cursor_name_counter);
    GVariant *load_reply = g_dbus_connection_call_sync(
        vrobot_state.bus, VROBOT_KWIN_SERVICE, VROBOT_SCRIPTING_PATH, VROBOT_SCRIPTING_INTERFACE,
        "loadScript", g_variant_new("(ss)", script_path, plugin), G_VARIANT_TYPE("(i)"),
        G_DBUS_CALL_FLAGS_NONE, 5000, NULL, &error);
    gint32 script_id = -1;
    if (load_reply) {
        g_variant_get(load_reply, "(i)", &script_id);
        g_variant_unref(load_reply);
    }
    if (script_id < 0) {
        vrobot_set_error("KWin refused to load the cursor script: %s",
                         error ? error->message : "unknown error");
        g_clear_error(&error);
        goto cleanup;
    }

    GVariant *start_reply = g_dbus_connection_call_sync(
        vrobot_state.bus, VROBOT_KWIN_SERVICE, VROBOT_SCRIPTING_PATH, VROBOT_SCRIPTING_INTERFACE,
        "start", g_variant_new("()"), G_VARIANT_TYPE("()"), G_DBUS_CALL_FLAGS_NONE, 5000, NULL,
        &error);
    if (!start_reply) {
        vrobot_set_error("KWin could not start the cursor script: %s",
                         error ? error->message : "unknown error");
        g_clear_error(&error);
        goto unload;
    }
    g_variant_unref(start_reply);

    const gint64 deadline = g_get_monotonic_time() + 2 * G_TIME_SPAN_SECOND;
    while (!cursor_ready && g_get_monotonic_time() < deadline) {
        while (g_main_context_pending(NULL)) {
            g_main_context_iteration(NULL, FALSE);
        }
        if (!cursor_ready) {
            g_usleep(1000);
        }
    }

    if (cursor_ready) {
        result = 0;
    } else {
        vrobot_set_error("timed out while asking KWin for the cursor position");
    }

unload:
    call_and_unref(VROBOT_KWIN_SERVICE, VROBOT_SCRIPTING_PATH, VROBOT_SCRIPTING_INTERFACE,
                   "unloadScript", g_variant_new("(s)", plugin), G_VARIANT_TYPE("(b)"));
cleanup:
    g_free(plugin);
    g_main_context_iteration(NULL, FALSE);
    call_and_unref("org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus",
                   "ReleaseName", g_variant_new("(s)", name), G_VARIANT_TYPE("(u)"));
    g_dbus_connection_unregister_object(vrobot_state.bus, registration);
    g_dbus_node_info_unref(node);
    return result;
}

int vrobot_linux_cursor_pos(int *x, int *y)
{
    vrobot_clear_error();
    if (vrobot_ensure_bus() < 0) {
        return -1;
    }

    cursor_x = 0;
    cursor_y = 0;
    cursor_ready = FALSE;
    cursor_name_counter++;

    gchar *name = g_strdup_printf("org.vrobot.Cursor.p%d.n%u", getpid(), cursor_name_counter);
    gchar *path = g_strdup_printf("/org/vrobot/Cursor/p%d_n%u", getpid(), cursor_name_counter);
    gchar *xml = g_strdup_printf(
        "<node><interface name='%s'><method name='Report'>"
        "<arg type='s' direction='in'/></method></interface></node>",
        name);
    gchar *script = g_strdup_printf(
        "(function() {\n"
        "    var p = workspace.cursorPos;\n"
        "    callDBus('%s', '%s', '%s', 'Report', p.x + ' ' + p.y);\n"
        "})();\n",
        name, path, name);

    gchar *script_path = NULL;
    GError *error = NULL;
    int fd = g_file_open_tmp("vrobot-cursor-XXXXXX.js", &script_path, &error);
    if (fd < 0) {
        vrobot_set_error("cannot create the cursor script: %s",
                         error ? error->message : "unknown error");
        g_clear_error(&error);
        g_free(name);
        g_free(path);
        g_free(xml);
        g_free(script);
        return -1;
    }

    const size_t script_size = strlen(script);
    const ssize_t written = write(fd, script, script_size);
    close(fd);
    if (written != (ssize_t)script_size) {
        vrobot_set_error("cannot write the cursor script");
        unlink(script_path);
        g_free(script_path);
        g_free(script);
        g_free(xml);
        g_free(path);
        g_free(name);
        return -1;
    }

    const int result = run_cursor_script(name, path, xml, script_path);

    unlink(script_path);
    g_free(script_path);
    g_free(script);
    g_free(xml);
    g_free(path);
    g_free(name);

    if (result == 0) {
        *x = cursor_x;
        *y = cursor_y;
    }
    return result;
}
