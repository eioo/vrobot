#include "vrobot_wayland.h"
#include "vrobot_internal.h"

#include <limits.h>

void vrobot_screen_read_regions(struct ei_device *device)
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
            vrobot_state.screen.width = width;
            vrobot_state.screen.height = height;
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
        vrobot_state.screen.workspace_x = min_x;
        vrobot_state.screen.workspace_y = min_y;
        vrobot_state.screen.workspace_width = max_x - min_x;
        vrobot_state.screen.workspace_height = max_y - min_y;
    }
}

int vrobot_linux_screen_size(int *width, int *height)
{
    vrobot_clear_error();
    if (vrobot_state.screen.width <= 0 || vrobot_state.screen.height <= 0) {
        if (vrobot_eis_ensure_pointer() < 0) {
            return -1;
        }
    }
    if (vrobot_state.screen.width <= 0 || vrobot_state.screen.height <= 0) {
        vrobot_set_error("KWin did not expose any output regions");
        return -1;
    }

    *width = vrobot_state.screen.width;
    *height = vrobot_state.screen.height;
    return 0;
}

int vrobot_linux_screen_bounds(int *x, int *y, int *width, int *height)
{
    vrobot_clear_error();
    if (vrobot_state.screen.workspace_width <= 0 || vrobot_state.screen.workspace_height <= 0) {
        if (vrobot_eis_ensure_pointer() < 0) {
            return -1;
        }
    }

    if (vrobot_state.screen.workspace_width <= 0 || vrobot_state.screen.workspace_height <= 0) {
        if (vrobot_state.screen.width <= 0 || vrobot_state.screen.height <= 0) {
            vrobot_set_error("KWin did not expose any output regions");
            return -1;
        }
        *x = 0;
        *y = 0;
        *width = vrobot_state.screen.width;
        *height = vrobot_state.screen.height;
        return 0;
    }

    *x = vrobot_state.screen.workspace_x;
    *y = vrobot_state.screen.workspace_y;
    *width = vrobot_state.screen.workspace_width;
    *height = vrobot_state.screen.workspace_height;
    return 0;
}
