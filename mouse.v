module vrobot

import time

// click presses and releases a mouse button.
pub fn click(button string) {
	mouse_down(button)
	mouse_up(button)
}

// double_click performs two consecutive clicks.
pub fn double_click(button string) {
	click(button)
	click(button)
}

// drag holds the left button while moving to (x, y).
pub fn drag(x int, y int) {
	mouse_down('left')
	defer {
		mouse_up('left')
	}
	move_mouse(x, y)
}

// drag_rel holds the left button while moving by an offset.
pub fn drag_rel(offset_x int, offset_y int) {
	start := mouse_pos()
	dest_x := start.x + offset_x
	dest_y := start.y + offset_y

	mouse_down('left')
	defer {
		mouse_up('left')
	}
	move_mouse(dest_x, dest_y)
}

// move_mouse_rel moves the cursor by an offset.
pub fn move_mouse_rel(offset_x int, offset_y int) {
	start := mouse_pos()
	move_mouse(start.x + offset_x, start.y + offset_y)
}

// move_mouse_smooth moves the cursor over duration_ms using a named tween.
pub fn move_mouse_smooth(x int, y int, duration_ms int, tween string) {
	start := mouse_pos()
	dist_x := f64(x - start.x)
	dist_y := f64(y - start.y)

	if duration_ms <= 0 {
		move_mouse(x, y)
		return
	}

	// Aim for roughly 60 frames per second, with a minimum of two frames so
	// even very short movements are interpolated.
	mut steps := duration_ms * 60 / 1000
	if steps < 2 {
		steps = 2
	} else if steps > 1000 {
		steps = 1000
	}

	ease := tween_by_name(tween)
	sleep_time := time.Duration(duration_ms) * time.millisecond / steps

	for i := 0; i <= steps; i++ {
		progress := f64(i) / f64(steps)
		factor := ease(progress)
		move_mouse(start.x + int(factor * dist_x), start.y + int(factor * dist_y))
		if i < steps {
			time.sleep(sleep_time)
		}
	}
	// Make sure the cursor ends exactly on the requested position even for
	// tweens whose numeric endpoint is only an approximation.
	move_mouse(x, y)
}

// move_mouse_smooth_rel moves the cursor by an offset using a named tween.
pub fn move_mouse_smooth_rel(offset_x int, offset_y int, duration_ms int, tween string) {
	start := mouse_pos()
	move_mouse_smooth(start.x + offset_x, start.y + offset_y, duration_ms, tween)
}
