module vrobot

import encoding.base64
import os

fn test_load_template_reports_missing_file() {
	load_template('__vrobot_missing_template__.png') or {
		assert err.msg().contains('cannot open image')
		return
	}
	assert false
}

fn test_load_template_decodes_png() {
	path := os.join_path(os.temp_dir(), 'vrobot-template-${os.getpid()}.png')
	png := base64.decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGPgUbL4DwACCgFmeGgpMwAAAABJRU5ErkJggg==')
	os.write_file(path, png.bytestr()) or { panic('cannot write template fixture: ${err}') }
	defer {
		os.rm(path) or {}
	}

	template := load_template(path) or { panic('cannot decode template fixture: ${err}') }
	assert template.width == 1
	assert template.height == 1
	assert template.pixels[0] == 12
	assert template.pixels[1] == 34
	assert template.pixels[2] == 56
	assert template.pixels[3] == 255
}
