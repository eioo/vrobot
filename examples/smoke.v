import os
import vrobot

fn main() {
	screen := vrobot.screen_size()
	assert screen.width > 0 && screen.height > 0
	println('screen: ${screen.width}x${screen.height} ok')

	start := vrobot.mouse_pos()
	println('cursor: ${start.x},${start.y} ok')

	// Move a little and put the cursor back where it was.
	target_x := if start.x > 20 { start.x - 20 } else { start.x + 20 }
	vrobot.move_mouse(target_x, start.y)
	moved := vrobot.mouse_pos()
	assert moved.x == target_x && moved.y == start.y
	vrobot.move_mouse(start.x, start.y)
	println('move: ok')

	if os.getenv('VROBOT_TEST_PIXEL') == '1' {
		color := vrobot.pixel_color(start.x, start.y)
		println('pixel: (${color.r}, ${color.g}, ${color.b}) ok')
	}

	if os.getenv('VROBOT_TEST_CLICK') == '1' {
		vrobot.click('left')
		println('click: ok')
	}

	println('SMOKE OK')
}
