module vrobot

import math

fn assert_close(actual f64, expected f64) {
	assert math.abs(actual - expected) < 1e-9
}

fn assert_endpoint(actual f64, expected f64) {
	// Elastic tweens only approach their endpoints asymptotically.
	assert math.abs(actual - expected) < 1e-3
}

fn test_normalize() {
	assert normalize(5.0, 0.0, 10.0) == 0.5
	assert normalize(0.0, 0.0, 10.0) == 0.0
	assert normalize(10.0, 0.0, 10.0) == 1.0
}

fn test_tween_by_name() {
	linear_tween := tween_by_name('linear')
	assert_close(linear_tween(0.25), 0.25)

	quad_tween := tween_by_name('ease_in_quad')
	assert_close(quad_tween(0.5), 0.25)
}

fn test_tween_endpoints() {
	names := [
		'linear',
		'ease_in_quad',
		'ease_out_quad',
		'ease_in_out_quad',
		'ease_in_cubic',
		'ease_out_cubic',
		'ease_in_out_cubic',
		'ease_in_quart',
		'ease_out_quart',
		'ease_in_out_quart',
		'ease_in_quint',
		'ease_out_quint',
		'ease_in_out_quint',
		'ease_in_sine',
		'ease_out_sine',
		'ease_in_out_sine',
		'ease_in_expo',
		'ease_out_expo',
		'ease_in_out_expo',
		'ease_in_circ',
		'ease_out_circ',
		'ease_in_out_circ',
		'ease_in_elastic',
		'ease_out_elastic',
		'ease_in_out_elastic',
		'ease_in_back',
		'ease_out_back',
		'ease_in_out_back',
		'ease_in_bounce',
		'ease_out_bounce',
		'ease_in_out_bounce',
	]
	for name in names {
		ease := tween_by_name(name)
		assert_endpoint(ease(0.0), 0.0)
		assert_endpoint(ease(1.0), 1.0)
	}
}

fn test_ease_out_circ() {
	// Regression test: this used to return the ease-in curve.
	assert_close(ease_out_circ(0.5), math.sqrt(1.0 - 0.25))
}
