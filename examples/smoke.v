import os
import time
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
	mut moved := vrobot.mouse_pos()
	mut attempts := 0
	for attempts < 100 && (moved.x != target_x || moved.y != start.y) {
		time.sleep(20 * time.millisecond)
		moved = vrobot.mouse_pos()
		attempts++
	}
	assert moved.x == target_x && moved.y == start.y
	vrobot.move_mouse(start.x, start.y)
	println('move: ok')

	if os.getenv('VROBOT_TEST_PIXEL') == '1' {
		color := vrobot.pixel_color(start.x, start.y)
		println('pixel: (${color.r}, ${color.g}, ${color.b}) ok')
	}

	if os.getenv('VROBOT_TEST_LOCATE') == '1' {
		color := vrobot.pixel_color(start.x, start.y)
		region := vrobot.Rect{
			x:      start.x - 50
			y:      start.y - 50
			width:  100
			height: 100
		}
		point := vrobot.locate_on_screen_in(region, color, 0) or {
			panic('locate_color did not find the cursor pixel')
		}
		found := vrobot.pixel_color(point.x, point.y)
		assert found == color
		println('locate color: ${point.x},${point.y} ok')
	}

	image := os.getenv('VROBOT_TEST_IMAGE')
	if image != '' {
		point := vrobot.locate_on_screen(image, 0) or {
			panic('locate_image did not find ${image}')
		}
		println('locate image: ${point.x},${point.y} ok')
	}

	if os.getenv('VROBOT_TEST_CLICK') == '1' {
		vrobot.click('left')
		println('click: ok')
	}

	println('SMOKE OK')
}
