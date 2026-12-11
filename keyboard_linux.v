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

fn key_spec(key string) (KeySpec, bool) {
	runes := key.runes()
	if runes.len == 1 {
		return linux_char_spec(runes[0])
	}

	raw := key.trim_space()
	if raw == '' {
		return KeySpec{}, false
	}

	raw_runes := raw.runes()
	if raw_runes.len == 1 {
		return linux_char_spec(raw_runes[0])
	}

	if spec := linux_named_keys[raw.to_lower()] {
		return spec, true
	}
	return KeySpec{}, false
}

fn linux_char_spec(r rune) (KeySpec, bool) {
	if r >= `a` && r <= `z` {
		return KeySpec{
			code: linux_letter_codes[r - `a`]
		}, true
	}
	if r >= `A` && r <= `Z` {
		return KeySpec{
			code:  linux_letter_codes[r - `A`]
			shift: true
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

fn modifier_code(mod string) int {
	return match mod {
		'ctrl' { 29 }
		'ctrl_r' { 97 }
		'shift' { 42 }
		'shift_r' { 54 }
		'alt' { 56 }
		'alt_r' { 100 }
		'cmd' { 125 }
		'cmd_r' { 126 }
		else { panic('vrobot: unknown modifier: ${mod}') }
	}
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
	'!':  KeySpec{ code: 2, shift: true }
	'@':  KeySpec{ code: 3, shift: true }
	'#':  KeySpec{ code: 4, shift: true }
	'$':  KeySpec{ code: 5, shift: true }
	'%':  KeySpec{ code: 6, shift: true }
	'^':  KeySpec{ code: 7, shift: true }
	'&':  KeySpec{ code: 8, shift: true }
	'*':  KeySpec{ code: 9, shift: true }
	'(':  KeySpec{ code: 10, shift: true }
	')':  KeySpec{ code: 11, shift: true }
	'_':  KeySpec{ code: 12, shift: true }
	'+':  KeySpec{ code: 13, shift: true }
	'{':  KeySpec{ code: 26, shift: true }
	'}':  KeySpec{ code: 27, shift: true }
	':':  KeySpec{ code: 39, shift: true }
	'"':  KeySpec{ code: 40, shift: true }
	'~':  KeySpec{ code: 41, shift: true }
	'|':  KeySpec{ code: 43, shift: true }
	'<':  KeySpec{ code: 51, shift: true }
	'>':  KeySpec{ code: 52, shift: true }
	'?':  KeySpec{ code: 53, shift: true }
}

const linux_named_keys = map[string]KeySpec{
	'esc':               KeySpec{ code: 1 }
	'escape':            KeySpec{ code: 1 }
	'backspace':         KeySpec{ code: 14 }
	'tab':               KeySpec{ code: 15 }
	'enter':             KeySpec{ code: 28 }
	'return':            KeySpec{ code: 28 }
	'ctrl':              KeySpec{ code: 29 }
	'control':           KeySpec{ code: 29 }
	'ctrll':             KeySpec{ code: 29 }
	'ctrl_l':            KeySpec{ code: 29 }
	'left_ctrl':         KeySpec{ code: 29 }
	'ctrlr':             KeySpec{ code: 97 }
	'ctrl_r':            KeySpec{ code: 97 }
	'right_ctrl':        KeySpec{ code: 97 }
	'shift':             KeySpec{ code: 42 }
	'shiftl':            KeySpec{ code: 42 }
	'shift_l':           KeySpec{ code: 42 }
	'left_shift':        KeySpec{ code: 42 }
	'shiftr':            KeySpec{ code: 54 }
	'shift_r':           KeySpec{ code: 54 }
	'right_shift':       KeySpec{ code: 54 }
	'alt':               KeySpec{ code: 56 }
	'altl':              KeySpec{ code: 56 }
	'alt_l':             KeySpec{ code: 56 }
	'left_alt':          KeySpec{ code: 56 }
	'altr':              KeySpec{ code: 100 }
	'alt_r':             KeySpec{ code: 100 }
	'altgr':             KeySpec{ code: 100 }
	'right_alt':         KeySpec{ code: 100 }
	'cmd':               KeySpec{ code: 125 }
	'command':           KeySpec{ code: 125 }
	'cmdl':              KeySpec{ code: 125 }
	'cmd_l':             KeySpec{ code: 125 }
	'left_win':          KeySpec{ code: 125 }
	'super':             KeySpec{ code: 125 }
	'meta':              KeySpec{ code: 125 }
	'win':               KeySpec{ code: 125 }
	'cmdr':              KeySpec{ code: 126 }
	'cmd_r':             KeySpec{ code: 126 }
	'right_win':         KeySpec{ code: 126 }
	'rwin':              KeySpec{ code: 126 }
	'space':             KeySpec{ code: 57 }
	'capslock':          KeySpec{ code: 58 }
	'caps':              KeySpec{ code: 58 }
	'f1':                KeySpec{ code: 59 }
	'f2':                KeySpec{ code: 60 }
	'f3':                KeySpec{ code: 61 }
	'f4':                KeySpec{ code: 62 }
	'f5':                KeySpec{ code: 63 }
	'f6':                KeySpec{ code: 64 }
	'f7':                KeySpec{ code: 65 }
	'f8':                KeySpec{ code: 66 }
	'f9':                KeySpec{ code: 67 }
	'f10':               KeySpec{ code: 68 }
	'f11':               KeySpec{ code: 87 }
	'f12':               KeySpec{ code: 88 }
	'f13':               KeySpec{ code: 183 }
	'f14':               KeySpec{ code: 184 }
	'f15':               KeySpec{ code: 185 }
	'f16':               KeySpec{ code: 186 }
	'f17':               KeySpec{ code: 187 }
	'f18':               KeySpec{ code: 188 }
	'f19':               KeySpec{ code: 189 }
	'f20':               KeySpec{ code: 190 }
	'f21':               KeySpec{ code: 191 }
	'f22':               KeySpec{ code: 192 }
	'f23':               KeySpec{ code: 193 }
	'f24':               KeySpec{ code: 194 }
	'home':              KeySpec{ code: 102 }
	'up':                KeySpec{ code: 103 }
	'pageup':            KeySpec{ code: 104 }
	'pgup':              KeySpec{ code: 104 }
	'left':              KeySpec{ code: 105 }
	'right':             KeySpec{ code: 106 }
	'end':               KeySpec{ code: 107 }
	'down':              KeySpec{ code: 108 }
	'pagedown':          KeySpec{ code: 109 }
	'pgdn':              KeySpec{ code: 109 }
	'insert':            KeySpec{ code: 110 }
	'delete':            KeySpec{ code: 111 }
	'num_lock':          KeySpec{ code: 69 }
	'num/':              KeySpec{ code: 98 }
	'num*':              KeySpec{ code: 55 }
	'num-':              KeySpec{ code: 74 }
	'num+':              KeySpec{ code: 78 }
	'num_enter':         KeySpec{ code: 96 }
	'num.':              KeySpec{ code: 83 }
	'num_clear':         KeySpec{ code: 69 }
	'num0':              KeySpec{ code: 82 }
	'num1':              KeySpec{ code: 79 }
	'num2':              KeySpec{ code: 80 }
	'num3':              KeySpec{ code: 81 }
	'num4':              KeySpec{ code: 75 }
	'num5':              KeySpec{ code: 76 }
	'num6':              KeySpec{ code: 77 }
	'num7':              KeySpec{ code: 71 }
	'num8':              KeySpec{ code: 72 }
	'num9':              KeySpec{ code: 73 }
	'num_equal':         KeySpec{ code: 117 }
	'numpad_0':          KeySpec{ code: 82 }
	'numpad_1':          KeySpec{ code: 79 }
	'numpad_2':          KeySpec{ code: 80 }
	'numpad_3':          KeySpec{ code: 81 }
	'numpad_4':          KeySpec{ code: 75 }
	'numpad_5':          KeySpec{ code: 76 }
	'numpad_6':          KeySpec{ code: 77 }
	'numpad_7':          KeySpec{ code: 71 }
	'numpad_8':          KeySpec{ code: 72 }
	'numpad_9':          KeySpec{ code: 73 }
	'numpad_lock':       KeySpec{ code: 69 }
	'print':             KeySpec{ code: 99 }
	'printscreen':       KeySpec{ code: 99 }
	'scroll_lock':       KeySpec{ code: 70 }
	'pause':             KeySpec{ code: 119 }
	'pause_break':       KeySpec{ code: 119 }
	'menu':              KeySpec{ code: 127 }
	'audio_mute':        KeySpec{ code: 113 }
	'audio_vol_down':    KeySpec{ code: 114 }
	'audio_vol_up':      KeySpec{ code: 115 }
	'audio_play':        KeySpec{ code: 164 }
	'audio_stop':        KeySpec{ code: 166 }
	'audio_pause':       KeySpec{ code: 164 }
	'audio_prev':        KeySpec{ code: 165 }
	'audio_next':        KeySpec{ code: 163 }
	'audio_rewind':      KeySpec{ code: 168 }
	'audio_forward':     KeySpec{ code: 208 }
	'audio_repeat':      KeySpec{ code: 439 }
	'audio_random':      KeySpec{ code: 410 }
	'lights_mon_up':     KeySpec{ code: 225 }
	'lights_mon_down':   KeySpec{ code: 224 }
	'lights_kbd_toggle': KeySpec{ code: 228 }
	'lights_kbd_up':     KeySpec{ code: 230 }
	'lights_kbd_down':   KeySpec{ code: 229 }
}
