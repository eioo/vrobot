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
fn C.CreateCompatibleDC(hdc voidptr) voidptr
fn C.CreateCompatibleBitmap(hdc voidptr, width int, height int) voidptr
fn C.SelectObject(hdc voidptr, obj voidptr) voidptr
fn C.BitBlt(dest voidptr, x int, y int, width int, height int, src voidptr, src_x int, src_y int, rop u32) int
fn C.GetDIBits(hdc voidptr, bitmap voidptr, start u32, lines u32, bits voidptr, info &C.BITMAPINFO, usage u32) int
fn C.DeleteObject(obj voidptr) int
fn C.DeleteDC(hdc voidptr) int

@[typedef]
struct C.BITMAPINFOHEADER {
	biSize          u32
	biWidth         i32
	biHeight        i32
	biPlanes        u16
	biBitCount      u16
	biCompression   u32
	biSizeImage     u32
	biXPelsPerMeter i32
	biYPelsPerMeter i32
	biClrUsed       u32
	biClrImportant  u32
}

@[typedef]
struct C.BITMAPINFO {
	bmiHeader C.BITMAPINFOHEADER
	bmiColors [1]u32
}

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
