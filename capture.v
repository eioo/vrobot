module vrobot

// ScreenCapture is a raw RGBA screenshot of a screen region.
struct ScreenCapture {
	width    int
	height   int
	pixels   []u8
	origin_x int
	origin_y int
	scale    f64
}

fn clamp_region(region Rect) Rect {
	return clamp_rect(region, screen_bounds())
}

fn clamp_rect(region Rect, bounds Rect) Rect {
	left := if region.x > bounds.x { region.x } else { bounds.x }
	top := if region.y > bounds.y { region.y } else { bounds.y }
	right := if region.x + region.width < bounds.x + bounds.width {
		region.x + region.width
	} else {
		bounds.x + bounds.width
	}
	bottom := if region.y + region.height < bounds.y + bounds.height {
		region.y + region.height
	} else {
		bounds.y + bounds.height
	}

	if right <= left || bottom <= top {
		return Rect{}
	}
	return Rect{
		x:      left
		y:      top
		width:  right - left
		height: bottom - top
	}
}

fn capture_point(capture ScreenCapture, x int, y int) Point {
	scale := if capture.scale > 0 { capture.scale } else { 1 }
	return Point{
		x: capture.origin_x + int(f64(x) / scale)
		y: capture.origin_y + int(f64(y) / scale)
	}
}
