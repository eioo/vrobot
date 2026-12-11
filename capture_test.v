module vrobot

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

fn test_capture_point_defaults_invalid_scale_to_one() {
	capture := ScreenCapture{
		origin_x: 30
		origin_y: 40
		scale:    0
	}
	point := capture_point(capture, 5, 6)
	assert point.x == 35
	assert point.y == 46
}

fn test_clamp_rect_keeps_inner_region() {
	got := clamp_rect(Rect{
		x:      5
		y:      6
		width:  7
		height: 8
	}, Rect{
		x:      0
		y:      0
		width:  20
		height: 20
	})
	assert got.x == 5
	assert got.y == 6
	assert got.width == 7
	assert got.height == 8
}

fn test_clamp_rect_clips_to_bounds() {
	got := clamp_rect(Rect{
		x:      -10
		y:      -5
		width:  50
		height: 40
	}, Rect{
		x:      0
		y:      0
		width:  30
		height: 20
	})
	assert got.x == 0
	assert got.y == 0
	assert got.width == 30
	assert got.height == 20
}

fn test_clamp_rect_returns_empty_outside_bounds() {
	got := clamp_rect(Rect{
		x:      50
		y:      50
		width:  10
		height: 10
	}, Rect{
		x:      0
		y:      0
		width:  20
		height: 20
	})
	assert got.width == 0
	assert got.height == 0
}
