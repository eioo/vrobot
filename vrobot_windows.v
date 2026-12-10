module vrobot

#flag windows -lgdi32
#include <windows.h>

@[typedef]
type COLORREF = int

fn C.mouse_event(int, int, int, int, int)
fn C.SetCursorPos(int, int)
fn C.GetCursorPos(point &Point) bool
fn C.GetDC(hwnd voidptr) voidptr
fn C.GetPixel(hdc voidptr, x int, y int) COLORREF
fn C.GetDesktopWindow() voidptr
fn C.ReleaseDC(hwnd voidptr, hdc voidptr) int
fn C.GetSystemMetrics(int) int

// get_r_value extracts the red channel from a COLORREF.
pub fn get_r_value(color COLORREF) int {
	return color & 0xFF
}

// get_g_value extracts the green channel from a COLORREF.
pub fn get_g_value(color COLORREF) int {
	return (color & 0xFF00) >> 8
}

// get_b_value extracts the blue channel from a COLORREF.
pub fn get_b_value(color COLORREF) int {
	return color >> 16
}
