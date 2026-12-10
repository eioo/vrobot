module vrobot

// Color is an RGB color value in the 0..255 range.
pub struct Color {
pub:
	r int
	g int
	b int
}

// Size describes a width and height in pixels.
pub struct Size {
pub:
	width  int
	height int
}

// Point describes a screen position in global coordinates.
pub struct Point {
pub:
	x int
	y int
}

// Rect describes a rectangular screen region in global coordinates.
pub struct Rect {
pub:
	x      int
	y      int
	width  int
	height int
}
