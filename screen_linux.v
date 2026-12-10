module vrobot

// pixel_color returns the color of the pixel at (x, y).
pub fn pixel_color(x int, y int) Color {
	mut r := 0
	mut g := 0
	mut b := 0
	linux_check(C.vrobot_linux_pixel_color(x, y, &r, &g, &b))
	return Color{
		r: r
		g: g
		b: b
	}
}

// screen_size returns the size of the largest screen in pixels.
pub fn screen_size() Size {
	mut width := 0
	mut height := 0
	linux_check(C.vrobot_linux_screen_size(&width, &height))
	return Size{
		width:  width
		height: height
	}
}
