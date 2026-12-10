module vrobot

// KWin/libei button numbers.
const mouse_left = 0
const mouse_right = 1
const mouse_middle = 2

fn mouse_button(button string) int {
	return match button {
		'left' { mouse_left }
		'right' { mouse_right }
		'middle' { mouse_middle }
		else { panic('Invalid mouse button: ${button}') }
	}
}

fn mouse_down(button string) {
	linux_check(C.vrobot_linux_pointer_button(mouse_button(button), 1))
}

fn mouse_up(button string) {
	linux_check(C.vrobot_linux_pointer_button(mouse_button(button), 0))
}

// move_mouse moves the cursor to (x, y).
pub fn move_mouse(x int, y int) {
	linux_check(C.vrobot_linux_pointer_move(x, y))
}

// mouse_pos returns the current cursor position.
pub fn mouse_pos() Point {
	mut x := 0
	mut y := 0
	linux_check(C.vrobot_linux_cursor_pos(&x, &y))
	return Point{
		x: x
		y: y
	}
}
