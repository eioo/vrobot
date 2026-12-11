module vrobot

// LocateTarget is either a Color or an image path.
pub type LocateTarget = Color | string

// locate_on_screen finds a color or an image anywhere on the combined screen.
// Colors return the first matching pixel. Images return the top-left corner of
// the first match. Use `?` to handle a missing match.
pub fn locate_on_screen(target LocateTarget, tolerance int) ?Point {
	return locate_on_screen_in(screen_bounds(), target, tolerance)
}

// locate_on_screen_in finds a color or image inside a screen region.
pub fn locate_on_screen_in(region Rect, target LocateTarget, tolerance int) ?Point {
	return match target {
		Color { locate_color_on_screen_in(region, target, tolerance) }
		string { locate_image_on_screen_in(region, target, tolerance) }
	}
}

// locate_color_on_screen returns the first pixel matching color.
pub fn locate_color_on_screen(color Color, tolerance int) ?Point {
	return locate_color_on_screen_in(screen_bounds(), color, tolerance)
}

// locate_color_on_screen_in returns the first pixel matching color in region.
pub fn locate_color_on_screen_in(region Rect, color Color, tolerance int) ?Point {
	area := clamp_region(region)
	if area.width <= 0 || area.height <= 0 {
		return none
	}

	capture := capture_region(area)
	return find_color(capture, color, tolerance)
}

// locate_image_on_screen returns the top-left corner of the first image match.
// PNG and JPEG files are supported. A missing or undecodable template panics.
pub fn locate_image_on_screen(path string, tolerance int) ?Point {
	return locate_image_on_screen_in(screen_bounds(), path, tolerance)
}

// locate_image_on_screen_in returns the top-left corner of the first image
// match inside region. PNG and JPEG files are supported. A missing or
// undecodable template panics with the decoder error.
pub fn locate_image_on_screen_in(region Rect, path string, tolerance int) ?Point {
	area := clamp_region(region)
	if area.width <= 0 || area.height <= 0 {
		return none
	}

	template := load_template(path) or { panic('vrobot: ${err}') }
	capture := capture_region(area)
	return find_image(capture, template, tolerance)
}
