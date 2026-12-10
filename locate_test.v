module vrobot

fn test_find_color() {
	capture := ScreenCapture{
		width:    4
		height:   2
		origin_x: 10
		origin_y: 20
		scale:    1
		pixels:   [
			10,
			0,
			0,
			255,
			20,
			0,
			0,
			255,
			30,
			0,
			0,
			255,
			40,
			0,
			0,
			255,
			11,
			0,
			0,
			255,
			21,
			0,
			0,
			255,
			31,
			0,
			0,
			255,
			41,
			0,
			0,
			255,
		]
	}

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
	capture := ScreenCapture{
		width:  4
		height: 4
		scale:  1
		pixels: [
			10,
			0,
			0,
			255,
			20,
			0,
			0,
			255,
			30,
			0,
			0,
			255,
			40,
			0,
			0,
			255,
			11,
			0,
			0,
			255,
			21,
			0,
			0,
			255,
			31,
			0,
			0,
			255,
			41,
			0,
			0,
			255,
			12,
			0,
			0,
			255,
			22,
			0,
			0,
			255,
			32,
			0,
			0,
			255,
			42,
			0,
			0,
			255,
			13,
			0,
			0,
			255,
			23,
			0,
			0,
			255,
			33,
			0,
			0,
			255,
			43,
			0,
			0,
			255,
		]
	}
	template := ImageTemplate{
		width:  2
		height: 2
		pixels: [
			21,
			0,
			0,
			255,
			31,
			0,
			0,
			255,
			22,
			0,
			0,
			255,
			32,
			0,
			0,
			255,
		]
	}

	found := find_image(capture, template, 0) or { panic('image not found') }
	assert found.x == 1
	assert found.y == 1
}

fn test_find_image_ignores_transparent_pixels() {
	capture := ScreenCapture{
		width:  3
		height: 3
		scale:  1
		pixels: [
			1,
			1,
			1,
			255,
			2,
			2,
			2,
			255,
			3,
			3,
			3,
			255,
			4,
			4,
			4,
			255,
			5,
			5,
			5,
			255,
			6,
			6,
			6,
			255,
			7,
			7,
			7,
			255,
			8,
			8,
			8,
			255,
			9,
			9,
			9,
			255,
		]
	}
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

fn test_capture_point_scales_to_logical_coordinates() {
	capture := ScreenCapture{
		width:    10
		height:   10
		origin_x: 100
		origin_y: 200
		scale:    2
	}
	point := capture_point(capture, 4, 2)
	assert point.x == 102
	assert point.y == 201
}
