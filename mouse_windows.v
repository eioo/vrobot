module vrobot

fn send_mouse_event(flag int) {
	C.mouse_event(flag, 0, 0, 0, 0)
}

fn mouse_down(button string) {
	match button {
		'left' { send_mouse_event(C.MOUSEEVENTF_LEFTDOWN) }
		'right' { send_mouse_event(C.MOUSEEVENTF_RIGHTDOWN) }
		'middle' { send_mouse_event(C.MOUSEEVENTF_MIDDLEDOWN) }
		else { panic('Invalid mouse button: ${button}') }
	}
}

fn mouse_up(button string) {
	match button {
		'left' { send_mouse_event(C.MOUSEEVENTF_LEFTUP) }
		'right' { send_mouse_event(C.MOUSEEVENTF_RIGHTUP) }
		'middle' { send_mouse_event(C.MOUSEEVENTF_MIDDLEUP) }
		else { panic('Invalid mouse button: ${button}') }
	}
}

// move_mouse moves the cursor to (x, y).
pub fn move_mouse(x int, y int) {
	C.SetCursorPos(x, y)
}

// mouse_pos returns the current cursor position.
pub fn mouse_pos() Point {
	mut point := Point{}
	if !C.GetCursorPos(&point) {
		panic('No cursor found')
	}
	return point
}
