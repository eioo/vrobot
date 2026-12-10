module vrobot

// pixel_color returns the color of the pixel at (x, y).
pub fn pixel_color(x int, y int) Color {
	hdc := C.GetDC(C.NULL)

	if hdc == C.NULL {
		panic('Could not get device context handle')
	}

	pixel := C.GetPixel(hdc, x, y)
	C.ReleaseDC(C.GetDesktopWindow(), hdc)

	return Color{
		r: get_r_value(pixel)
		g: get_g_value(pixel)
		b: get_b_value(pixel)
	}
}

// screen_size returns the size of the primary screen in pixels.
pub fn screen_size() Size {
	width := int(C.GetSystemMetrics(C.SM_CXSCREEN))
	height := int(C.GetSystemMetrics(C.SM_CYSCREEN))

	return Size{
		width:  width
		height: height
	}
}
