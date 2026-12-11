module vrobot

fn red_capture(width int, height int, values []u8, origin_x int, origin_y int, scale f64) ScreenCapture {
	mut pixels := []u8{len: width * height * 4}
	for i, value in values {
		pixels[i * 4] = value
		pixels[i * 4 + 3] = 255
	}
	return ScreenCapture{
		width:    width
		height:   height
		pixels:   pixels
		origin_x: origin_x
		origin_y: origin_y
		scale:    scale
	}
}

fn red_template(width int, height int, values []u8) ImageTemplate {
	mut pixels := []u8{len: width * height * 4}
	for i, value in values {
		pixels[i * 4] = value
		pixels[i * 4 + 3] = 255
	}
	return ImageTemplate{
		width:  width
		height: height
		pixels: pixels
	}
}

fn gray_capture(width int, height int, values []u8) ScreenCapture {
	mut pixels := []u8{len: width * height * 4}
	for i, value in values {
		pixels[i * 4] = value
		pixels[i * 4 + 1] = value
		pixels[i * 4 + 2] = value
		pixels[i * 4 + 3] = 255
	}
	return ScreenCapture{
		width:  width
		height: height
		pixels: pixels
		scale:  1
	}
}

fn test_find_color() {
	capture := red_capture(4, 2, [10, 20, 30, 40, 11, 21, 31, 41], 10, 20, 1)

	found := find_color(capture, Color{
		r: 30
	}, 0) or { panic('color not found') }
	assert found.x == 12
	assert found.y == 20

	near := find_color(capture, Color{
		r: 31
	}, 1) or { panic('color not found with tolerance') }
	assert near.x == 12
	assert near.y == 20

	missing := find_color(capture, Color{
		r: 99
	}, 0) or { Point{ x: -1, y: -1 } }
	assert missing.x == -1 && missing.y == -1
}

fn test_find_image() {
	// Rows are 10..13, 20..23, 30..33, 40..43 in the red channel.
	capture := red_capture(4, 4, [
		10,
		20,
		30,
		40,
		11,
		21,
		31,
		41,
		12,
		22,
		32,
		42,
		13,
		23,
		33,
		43,
	], 0, 0, 1)
	template := red_template(2, 2, [21, 31, 22, 32])

	found := find_image(capture, template, 0) or { panic('image not found') }
	assert found.x == 1
	assert found.y == 1
}

fn test_find_image_ignores_transparent_pixels() {
	capture := gray_capture(3, 3, [
		1,
		2,
		3,
		4,
		5,
		6,
		7,
		8,
		9,
	])
	template := ImageTemplate{
		width:  2
		height: 2
		pixels: [
			0,
			0,
			0,
			0,
			6,
			6,
			6,
			255,
			0,
			0,
			0,
			0,
			9,
			9,
			9,
			255,
		]
	}

	found := find_image(capture, template, 0) or { panic('image not found') }
	assert found.x == 1
	assert found.y == 1
}

fn test_find_image_rejects_fully_transparent_template() {
	capture := gray_capture(3, 3, [
		1,
		2,
		3,
		4,
		5,
		6,
		7,
		8,
		9,
	])
	template := ImageTemplate{
		width:  2
		height: 2
		pixels: [
			0,
			0,
			0,
			0,
			0,
			0,
			0,
			0,
			0,
			0,
			0,
			0,
			0,
			0,
			0,
			0,
		]
	}

	found := find_image(capture, template, 0) or { Point{ x: -1, y: -1 } }
	assert found.x == -1 && found.y == -1
}

fn test_find_image_rejects_template_larger_than_capture() {
	capture := gray_capture(1, 1, [1])
	template := red_template(2, 2, [1, 2, 3, 4])

	found := find_image(capture, template, 0) or { Point{ x: -1, y: -1 } }
	assert found.x == -1 && found.y == -1
}
