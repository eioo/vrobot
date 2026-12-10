module vrobot

import image
import image.jpeg as _
import image.png as _
import math
import os

// LocateTarget is either a Color or an image path.
pub type LocateTarget = Color | string

// ScreenCapture is a raw RGBA screenshot of a screen region.
struct ScreenCapture {
	width    int
	height   int
	pixels   []u8
	origin_x int
	origin_y int
	scale    f64
}

// ImageTemplate is a decoded image used for template matching.
struct ImageTemplate {
	width  int
	height int
	pixels []u8
}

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
// PNG and JPEG files are supported.
pub fn locate_image_on_screen(path string, tolerance int) ?Point {
	return locate_image_on_screen_in(screen_bounds(), path, tolerance)
}

// locate_image_on_screen_in returns the top-left corner of the first image
// match inside region. PNG and JPEG files are supported.
pub fn locate_image_on_screen_in(region Rect, path string, tolerance int) ?Point {
	area := clamp_region(region)
	if area.width <= 0 || area.height <= 0 {
		return none
	}

	template := load_template(path)
	if template.width <= 0 || template.height <= 0 {
		return none
	}

	capture := capture_region(area)
	return find_image(capture, template, tolerance)
}

fn clamp_region(region Rect) Rect {
	bounds := screen_bounds()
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

fn clamp_tolerance(tolerance int) int {
	if tolerance < 0 {
		return 0
	}
	if tolerance > 255 {
		return 255
	}
	return tolerance
}

fn color_matches(r u8, g u8, b u8, color Color, tolerance int) bool {
	return math.abs(int(r) - color.r) <= tolerance && math.abs(int(g) - color.g) <= tolerance
		&& math.abs(int(b) - color.b) <= tolerance
}

fn find_color(capture ScreenCapture, color Color, tolerance int) ?Point {
	tol := clamp_tolerance(tolerance)
	for y in 0 .. capture.height {
		row := y * capture.width * 4
		for x in 0 .. capture.width {
			index := row + x * 4
			if color_matches(capture.pixels[index], capture.pixels[index + 1], capture.pixels[index + 2],
				color, tol) {
				return capture_point(capture, x, y)
			}
		}
	}
	return none
}

fn find_image(capture ScreenCapture, template ImageTemplate, tolerance int) ?Point {
	if template.width > capture.width || template.height > capture.height {
		return none
	}

	tol := clamp_tolerance(tolerance)
	mut anchor_x := -1
	mut anchor_y := -1
	for y in 0 .. template.height {
		for x in 0 .. template.width {
			index := (y * template.width + x) * 4
			if template.pixels[index + 3] != 0 {
				anchor_x = x
				anchor_y = y
				break
			}
		}
		if anchor_x >= 0 {
			break
		}
	}

	// A fully transparent template cannot be found.
	if anchor_x < 0 {
		return none
	}

	anchor_index := (anchor_y * template.width + anchor_x) * 4
	anchor_r := template.pixels[anchor_index]
	anchor_g := template.pixels[anchor_index + 1]
	anchor_b := template.pixels[anchor_index + 2]

	for screen_y in 0 .. capture.height - template.height + 1 {
		for screen_x in 0 .. capture.width - template.width + 1 {
			index := ((screen_y + anchor_y) * capture.width + screen_x + anchor_x) * 4
			if !color_matches(capture.pixels[index], capture.pixels[index + 1],
				capture.pixels[index + 2], Color{
					r: int(anchor_r)
					g: int(anchor_g)
					b: int(anchor_b)
				}, tol) {
				continue
			}
			if template_matches(capture, template, screen_x, screen_y, tol) {
				return capture_point(capture, screen_x, screen_y)
			}
		}
	}
	return none
}

fn template_matches(capture ScreenCapture, template ImageTemplate, screen_x int, screen_y int, tolerance int) bool {
	for y in 0 .. template.height {
		screen_row := (screen_y + y) * capture.width
		template_row := y * template.width
		for x in 0 .. template.width {
			template_index := (template_row + x) * 4
			if template.pixels[template_index + 3] == 0 {
				continue
			}
			screen_index := (screen_row + screen_x + x) * 4
			if !color_matches(capture.pixels[screen_index], capture.pixels[screen_index + 1],
				capture.pixels[screen_index + 2], Color{
					r: int(template.pixels[template_index])
					g: int(template.pixels[template_index + 1])
					b: int(template.pixels[template_index + 2])
				}, tolerance) {
				return false
			}
		}
	}
	return true
}

fn capture_point(capture ScreenCapture, x int, y int) Point {
	scale := if capture.scale > 0 { capture.scale } else { 1 }
	return Point{
		x: capture.origin_x + int(f64(x) / scale)
		y: capture.origin_y + int(f64(y) / scale)
	}
}

fn load_template(path string) ImageTemplate {
	mut file := os.open(path) or { panic('vrobot: cannot open image ${path}: ${err}') }
	defer {
		file.close()
	}

	img, _ := image.decode(file) or { panic('vrobot: cannot decode image ${path}: ${err}') }
	bounds := img.bounds()
	width := bounds.dx()
	height := bounds.dy()
	mut pixels := []u8{len: width * height * 4}
	for y in 0 .. height {
		for x in 0 .. width {
			r, g, b, a := img.at(bounds.min.x + x, bounds.min.y + y).rgba()
			index := (y * width + x) * 4
			pixels[index] = u8(r >> 8)
			pixels[index + 1] = u8(g >> 8)
			pixels[index + 2] = u8(b >> 8)
			pixels[index + 3] = u8(a >> 8)
		}
	}
	return ImageTemplate{
		width:  width
		height: height
		pixels: pixels
	}
}
