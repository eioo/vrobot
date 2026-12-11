module vrobot

#flag linux -I @VMODROOT/c
#flag linux @VMODROOT/c/vrobot_core.c
#flag linux @VMODROOT/c/vrobot_eis.c
#flag linux @VMODROOT/c/vrobot_pointer.c
#flag linux @VMODROOT/c/vrobot_keyboard.c
#flag linux @VMODROOT/c/vrobot_screen.c
#flag linux @VMODROOT/c/vrobot_cursor.c
#flag linux @VMODROOT/c/vrobot_image.c
#flag linux @VMODROOT/c/vrobot_screenshot.c
#pkgconfig gio-2.0 gio-unix-2.0 libei-1.0 xkbcommon
#include "vrobot_wayland.h"

fn C.vrobot_linux_pointer_move(x int, y int) int
fn C.vrobot_linux_pointer_button(button int, pressed int) int
fn C.vrobot_linux_keyboard_key(keycode int, pressed int) int
fn C.vrobot_linux_keyboard_text(text &char) int
fn C.vrobot_linux_cursor_pos(x &int, y &int) int
fn C.vrobot_linux_screen_size(width &int, height &int) int
fn C.vrobot_linux_screen_bounds(x &int, y &int, width &int, height &int) int
fn C.vrobot_linux_capture_area(x int, y int, width int, height int, out_width &int, out_height &int, out_scale &f64) voidptr
fn C.vrobot_linux_capture_free(pixels voidptr)
fn C.vrobot_linux_pixel_color(x int, y int, r &int, g &int, b &int) int
fn C.vrobot_linux_last_error() &char

fn linux_last_error() string {
	unsafe {
		return C.vrobot_linux_last_error().vstring()
	}
}

fn linux_check(result int) {
	if result < 0 {
		panic('vrobot: ${linux_last_error()}')
	}
}
