module vrobot

import math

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
