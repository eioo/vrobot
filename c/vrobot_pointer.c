#include "vrobot_wayland.h"
#include "vrobot_internal.h"

#define VROBOT_MOUSE_LEFT 0
#define VROBOT_MOUSE_RIGHT 1
#define VROBOT_MOUSE_MIDDLE 2

#define VROBOT_BTN_LEFT 0x110
#define VROBOT_BTN_RIGHT 0x111
#define VROBOT_BTN_MIDDLE 0x112

int vrobot_linux_pointer_move(int x, int y)
{
    vrobot_clear_error();
    if (vrobot_eis_ensure_pointer() < 0) {
        return -1;
    }
    vrobot_eis_pump();
    if (!vrobot_state.eis.pointer_ready || !vrobot_state.eis.pointer) {
        vrobot_set_error("the KWin EIS pointer is no longer available");
        return -1;
    }

    ei_device_pointer_motion_absolute(vrobot_state.eis.pointer, x, y);
    ei_device_frame(vrobot_state.eis.pointer, vrobot_eis_now());
    return 0;
}

int vrobot_linux_pointer_button(int button, int pressed)
{
    vrobot_clear_error();
    if (vrobot_eis_ensure_pointer() < 0) {
        return -1;
    }
    vrobot_eis_pump();
    if (!vrobot_state.eis.pointer_ready || !vrobot_state.eis.pointer) {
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

    ei_device_button_button(vrobot_state.eis.pointer, code, pressed != 0);
    ei_device_frame(vrobot_state.eis.pointer, vrobot_eis_now());
    return 0;
}
