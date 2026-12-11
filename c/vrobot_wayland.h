#ifndef VROBOT_WAYLAND_H
#define VROBOT_WAYLAND_H

/*
 * Native KDE Plasma (KWin) Wayland backend for vrobot.
 *
 * Input is injected through KWin's EIS endpoint using libei. Screen capture
 * uses KWin's ScreenShot2 D-Bus interface. The cursor position is read from
 * KWin's scripting API.
 */

#ifdef __cplusplus
extern "C" {
#endif

int vrobot_linux_pointer_move(int x, int y);
int vrobot_linux_pointer_button(int button, int pressed);
int vrobot_linux_keyboard_key(int keycode, int pressed);
int vrobot_linux_keyboard_text(const char *text);
int vrobot_linux_cursor_pos(int *x, int *y);
int vrobot_linux_screen_size(int *width, int *height);
int vrobot_linux_screen_bounds(int *x, int *y, int *width, int *height);
unsigned char *vrobot_linux_capture_area(int x, int y, int width, int height,
                                         int *out_width, int *out_height, double *out_scale);
void vrobot_linux_capture_free(unsigned char *pixels);
int vrobot_linux_pixel_color(int x, int y, int *r, int *g, int *b);
const char *vrobot_linux_last_error(void);

#ifdef __cplusplus
}
#endif

#endif
