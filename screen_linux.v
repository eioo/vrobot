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

// screen_bounds returns the combined bounds of all outputs.
pub fn screen_bounds() Rect {
	mut x := 0
	mut y := 0
	mut width := 0
	mut height := 0
	linux_check(C.vrobot_linux_screen_bounds(&x, &y, &width, &height))
	return Rect{
		x:      x
		y:      y
		width:  width
		height: height
	}
}

fn capture_region(region Rect) ScreenCapture {
	mut width := 0
	mut height := 0
	mut scale := f64(1)
	pixels_ptr := C.vrobot_linux_capture_area(region.x, region.y, region.width, region.height, &width, &height,
		&scale)
	if isnil(pixels_ptr) {
		panic('vrobot: ${linux_last_error()}')
	}
	length := width * height * 4
	mut pixels := []u8{len: length}
	unsafe {
		vmemcpy(pixels.data, pixels_ptr, int(length))
	}
	C.vrobot_linux_capture_free(pixels_ptr)
	return ScreenCapture{
		width:    width
		height:   height
		pixels:   pixels
		origin_x: region.x
		origin_y: region.y
		scale:    if scale > 0 { scale } else { 1 }
	}
}
