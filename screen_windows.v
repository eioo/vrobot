module vrobot

const sm_xvirtualscreen = 76
const sm_yvirtualscreen = 77
const sm_cxvirtualscreen = 78
const sm_cyvirtualscreen = 79
const srccopy = u32(0x00CC0020)
const bi_rgb = u32(0)
const dib_rgb_colors = u32(0)

// pixel_color returns the color of the pixel at (x, y).
pub fn pixel_color(x int, y int) Color {
	hdc := C.GetDC(C.NULL)

	if hdc == C.NULL {
		panic('Could not get device context handle')
	}

	pixel := C.GetPixel(hdc, x, y)
	C.ReleaseDC(C.NULL, hdc)
	if pixel == -1 {
		panic('Could not read the pixel at ${x}, ${y}')
	}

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

// screen_bounds returns the combined bounds of all screens.
pub fn screen_bounds() Rect {
	x := int(C.GetSystemMetrics(sm_xvirtualscreen))
	y := int(C.GetSystemMetrics(sm_yvirtualscreen))
	width := int(C.GetSystemMetrics(sm_cxvirtualscreen))
	height := int(C.GetSystemMetrics(sm_cyvirtualscreen))
	if width <= 0 || height <= 0 {
		size := screen_size()
		return Rect{
			width:  size.width
			height: size.height
		}
	}
	return Rect{
		x:      x
		y:      y
		width:  width
		height: height
	}
}

fn capture_region(region Rect) ScreenCapture {
	width := region.width
	height := region.height
	if width <= 0 || height <= 0 {
		panic('vrobot: screenshot area must have a positive size')
	}

	screen_dc := C.GetDC(C.NULL)
	if isnil(screen_dc) {
		panic('vrobot: could not get the screen device context')
	}
	defer {
		C.ReleaseDC(C.NULL, screen_dc)
	}

	memory_dc := C.CreateCompatibleDC(screen_dc)
	if isnil(memory_dc) {
		panic('vrobot: could not create a memory device context')
	}
	defer {
		C.DeleteDC(memory_dc)
	}

	bitmap := C.CreateCompatibleBitmap(screen_dc, width, height)
	if isnil(bitmap) {
		panic('vrobot: could not create a compatible bitmap')
	}
	defer {
		C.DeleteObject(bitmap)
	}

	old_bitmap := C.SelectObject(memory_dc, bitmap)
	defer {
		C.SelectObject(memory_dc, old_bitmap)
	}

	if C.BitBlt(memory_dc, 0, 0, width, height, screen_dc, region.x, region.y,
		srccopy) == 0 {
		panic('vrobot: could not capture the screen region')
	}
	// GetDIBits requires the bitmap not to be selected into a device context.
	C.SelectObject(memory_dc, old_bitmap)

	mut info := C.BITMAPINFO{
		bmiHeader: C.BITMAPINFOHEADER{
			biSize:        u32(sizeof(C.BITMAPINFOHEADER))
			biWidth:       i32(width)
			biHeight:      -i32(height)
			biPlanes:      1
			biBitCount:    32
			biCompression: bi_rgb
		}
	}
	mut pixels := []u8{len: width * height * 4}
	lines := C.GetDIBits(memory_dc, bitmap, 0, u32(height), pixels.data, &info, dib_rgb_colors)
	if lines == 0 {
		panic('vrobot: could not read the captured pixels')
	}

	// GetDIBits returns BGRA. vrobot uses RGBA everywhere.
	for i := 0; i < pixels.len; i += 4 {
		blue := pixels[i]
		pixels[i] = pixels[i + 2]
		pixels[i + 2] = blue
		pixels[i + 3] = 255
	}

	return ScreenCapture{
		width:    width
		height:   height
		pixels:   pixels
		origin_x: region.x
		origin_y: region.y
		scale:    1
	}
}
