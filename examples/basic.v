import vrobot

fn main() {
	screen := vrobot.screen_size()
	println('Screen size: ${screen.width}x${screen.height}')

	pos := vrobot.mouse_pos()
	println('Mouse position: ${pos.x}, ${pos.y}')

	color := vrobot.pixel_color(pos.x, pos.y)
	println('Pixel color: (${color.r}, ${color.g}, ${color.b})')

	// Move the cursor a little and put it back.
	vrobot.move_mouse(pos.x + 100, pos.y + 100)
	vrobot.move_mouse_smooth(pos.x, pos.y, 250, 'ease_in_out_quad')
	println('Moved mouse back to: ${vrobot.mouse_pos()}')
}
