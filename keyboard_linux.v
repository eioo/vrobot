module vrobot

// KWin/libei key codes use the Linux evdev numbering.

const linux_letter_codes = [30, 48, 46, 32, 18, 33, 34, 35, 23, 36, 37, 38, 50, 49, 24, 25, 16,
	19, 31, 20, 22, 47, 17, 45, 21, 44]!
const linux_digit_codes = [11, 2, 3, 4, 5, 6, 7, 8, 9, 10]!

fn keyboard_key(code int, pressed bool) {
	linux_check(C.vrobot_linux_keyboard_key(code, if pressed { 1 } else { 0 }))
}

fn type_text_platform(text string) {
	linux_check(C.vrobot_linux_keyboard_text(text.str))
}

fn platform_key_code(def KeyDef) int {
	return def.linux
}

fn platform_char_spec(r rune) (KeySpec, bool) {
	if r >= `a` && r <= `z` {
		return KeySpec{
			code: linux_letter_codes[r - `a`]
		}, true
	}
	if r >= `A` && r <= `Z` {
		return KeySpec{
			code:      linux_letter_codes[r - `A`]
			modifiers: ['shift']
		}, true
	}
	if r >= `0` && r <= `9` {
		return KeySpec{
			code: linux_digit_codes[r - `0`]
		}, true
	}

	if r == `\n` || r == `\r` {
		return KeySpec{ code: 28 }, true
	}
	if r == `\t` {
		return KeySpec{ code: 15 }, true
	}
	if r == `\b` {
		return KeySpec{ code: 14 }, true
	}
	if r == `\x1b` {
		return KeySpec{ code: 1 }, true
	}
	if r == `\x7f` {
		return KeySpec{ code: 111 }, true
	}

	if spec := linux_symbol_keys[r.str()] {
		return spec, true
	}
	return KeySpec{}, false
}

const linux_symbol_keys = map[string]KeySpec{
	' ':  KeySpec{ code: 57 }
	'-':  KeySpec{ code: 12 }
	'=':  KeySpec{ code: 13 }
	'[':  KeySpec{ code: 26 }
	']':  KeySpec{ code: 27 }
	';':  KeySpec{ code: 39 }
	"'":  KeySpec{ code: 40 }
	'`':  KeySpec{ code: 41 }
	'\\': KeySpec{ code: 43 }
	',':  KeySpec{ code: 51 }
	'.':  KeySpec{ code: 52 }
	'/':  KeySpec{ code: 53 }
	'!':  KeySpec{ code: 2, modifiers: ['shift'] }
	'@':  KeySpec{ code: 3, modifiers: ['shift'] }
	'#':  KeySpec{ code: 4, modifiers: ['shift'] }
	'$':  KeySpec{ code: 5, modifiers: ['shift'] }
	'%':  KeySpec{ code: 6, modifiers: ['shift'] }
	'^':  KeySpec{ code: 7, modifiers: ['shift'] }
	'&':  KeySpec{ code: 8, modifiers: ['shift'] }
	'*':  KeySpec{ code: 9, modifiers: ['shift'] }
	'(':  KeySpec{ code: 10, modifiers: ['shift'] }
	')':  KeySpec{ code: 11, modifiers: ['shift'] }
	'_':  KeySpec{ code: 12, modifiers: ['shift'] }
	'+':  KeySpec{ code: 13, modifiers: ['shift'] }
	'{':  KeySpec{ code: 26, modifiers: ['shift'] }
	'}':  KeySpec{ code: 27, modifiers: ['shift'] }
	':':  KeySpec{ code: 39, modifiers: ['shift'] }
	'"':  KeySpec{ code: 40, modifiers: ['shift'] }
	'~':  KeySpec{ code: 41, modifiers: ['shift'] }
	'|':  KeySpec{ code: 43, modifiers: ['shift'] }
	'<':  KeySpec{ code: 51, modifiers: ['shift'] }
	'>':  KeySpec{ code: 52, modifiers: ['shift'] }
	'?':  KeySpec{ code: 53, modifiers: ['shift'] }
}
