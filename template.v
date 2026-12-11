module vrobot

import image
import image.jpeg as _
import image.png as _
import os

// ImageTemplate is a decoded image used for template matching.
struct ImageTemplate {
	width  int
	height int
	pixels []u8
}

// load_template decodes a PNG or JPEG into RGBA. Callers decide whether a
// missing or undecodable file is fatal or should be reported to their caller.
fn load_template(path string) !ImageTemplate {
	mut file := os.open(path) or { return error('cannot open image ${path}: ${err}') }
	defer {
		file.close()
	}

	img, _ := image.decode(file) or { return error('cannot decode image ${path}: ${err}') }
	bounds := img.bounds()
	width := bounds.dx()
	height := bounds.dy()
	if width <= 0 || height <= 0 {
		return error('image ${path} has no pixels')
	}

	mut pixels := []u8{len: width * height * 4}
	for y in 0 .. height {
		for x in 0 .. width {
			r, g, b, a := img.at(bounds.min.x + x, bounds.min.y + y).rgba()
			index := (y * width + x) * 4
			pixels[index] = u8(r >> 8)
			pixels[index + 1] = u8(g >> 8)
			pixels[index + 2] = u8(b >> 8)
			pixels[index + 3] = u8(a >> 8)
		}
	}
	return ImageTemplate{
		width:  width
		height: height
		pixels: pixels
	}
}
