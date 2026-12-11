module vrobot

// Win32 keyboard injection uses virtual-key codes and SendInput.

#flag windows -I @VMODROOT/c
#flag windows @VMODROOT/c/vrobot_windows_keys.c
#flag windows -luser32
#include "vrobot_windows_keys.h"

const keyeventf_extendedkey = u32(0x0001)
const keyeventf_keyup = u32(0x0002)
const mapvk_vk_to_vsc = u32(0)

fn C.vrobot_windows_key(vk u16, scan u16, flags u32) int
fn C.vrobot_windows_unicode(unit u16, up int) int
fn C.MapVirtualKeyW(code u32, map_type u32) u32
fn C.VkKeyScanW(ch u16) i16

fn keyboard_key(code int, pressed bool) {
	send_vk(u16(code), !pressed)
}

fn type_text_platform(text string) {
	for r in text.runes() {
		if r <= 0xffff {
			send_unicode(u16(r))
			continue
		}
		value := u32(r) - 0x10000
		send_unicode(u16(0xd800 + (value >> 10)))
		send_unicode(u16(0xdc00 + (value & 0x3ff)))
	}
}

fn send_vk(vk u16, up bool) {
	mut flags := u32(0)
	if extended_keys[vk] {
		flags |= keyeventf_extendedkey
	}
	if up {
		flags |= keyeventf_keyup
	}

	scan := u16(C.MapVirtualKeyW(u32(vk), mapvk_vk_to_vsc))
	if C.vrobot_windows_key(vk, scan, flags) != 0 {
		panic('vrobot: SendInput failed')
	}
}

fn send_unicode(unit u16) {
	if C.vrobot_windows_unicode(unit, 0) != 0 {
		panic('vrobot: SendInput failed')
	}
	if C.vrobot_windows_unicode(unit, 1) != 0 {
		panic('vrobot: SendInput failed')
	}
}

fn key_spec(key string) (KeySpec, bool) {
	runes := key.runes()
	if runes.len == 1 {
		return windows_char_spec(runes[0])
	}

	raw := key.trim_space()
	if raw == '' {
		return KeySpec{}, false
	}

	raw_runes := raw.runes()
	if raw_runes.len == 1 {
		return windows_char_spec(raw_runes[0])
	}

	if spec := windows_named_keys[raw.to_lower()] {
		return spec, true
	}
	return KeySpec{}, false
}

fn windows_char_spec(r rune) (KeySpec, bool) {
	if r > 0xffff {
		return KeySpec{}, false
	}

	match r {
		`\n`, `\r` { return KeySpec{ code: 0x0d }, true }
		`\t` { return KeySpec{ code: 0x09 }, true }
		`\b` { return KeySpec{ code: 0x08 }, true }
		`\x1b` { return KeySpec{ code: 0x1b }, true }
		`\x7f` { return KeySpec{ code: 0x2e }, true }
		else {}
	}

	result := C.VkKeyScanW(u16(r))
	if result == -1 {
		return KeySpec{}, false
	}
	value := u16(result)
	state := (value >> 8) & 0xff
	return KeySpec{
		code:  int(value & 0xff)
		shift: state & 0x01 != 0
		ctrl:  state & 0x02 != 0
		alt:   state & 0x04 != 0
	}, true
}

fn modifier_code(mod string) int {
	return match mod {
		'ctrl' { 0xa2 }
		'ctrl_r' { 0xa3 }
		'shift' { 0xa0 }
		'shift_r' { 0xa1 }
		'alt' { 0xa4 }
		'alt_r' { 0xa5 }
		'cmd' { 0x5b }
		'cmd_r' { 0x5c }
		else { panic('vrobot: unknown modifier: ${mod}') }
	}
}

const extended_keys = map[u16]bool{
	0xa3: true // VK_RCONTROL
	0xa5: true // VK_RMENU
	0x2d: true // VK_INSERT
	0x2e: true // VK_DELETE
	0x24: true // VK_HOME
	0x23: true // VK_END
	0x21: true // VK_PRIOR
	0x22: true // VK_NEXT
	0x25: true // VK_LEFT
	0x27: true // VK_RIGHT
	0x26: true // VK_UP
	0x28: true // VK_DOWN
	0x90: true // VK_NUMLOCK
	0x2c: true // VK_SNAPSHOT
	0x13: true // VK_PAUSE
	0x5b: true // VK_LWIN
	0x5c: true // VK_RWIN
	0x5d: true // VK_APPS
	0x6f: true // VK_DIVIDE
	0xad: true // VK_VOLUME_MUTE
	0xae: true // VK_VOLUME_DOWN
	0xaf: true // VK_VOLUME_UP
	0xb3: true // VK_MEDIA_PLAY_PAUSE
	0xb2: true // VK_MEDIA_STOP
	0xb1: true // VK_MEDIA_PREV_TRACK
	0xb0: true // VK_MEDIA_NEXT_TRACK
}

const windows_named_keys = map[string]KeySpec{
	'enter':          KeySpec{ code: 0x0d }
	'return':         KeySpec{ code: 0x0d }
	'tab':            KeySpec{ code: 0x09 }
	'space':          KeySpec{ code: 0x20 }
	'backspace':      KeySpec{ code: 0x08 }
	'delete':         KeySpec{ code: 0x2e }
	'esc':            KeySpec{ code: 0x1b }
	'escape':         KeySpec{ code: 0x1b }
	'up':             KeySpec{ code: 0x26 }
	'down':           KeySpec{ code: 0x28 }
	'left':           KeySpec{ code: 0x25 }
	'right':          KeySpec{ code: 0x27 }
	'home':           KeySpec{ code: 0x24 }
	'end':            KeySpec{ code: 0x23 }
	'pageup':         KeySpec{ code: 0x21 }
	'pgup':           KeySpec{ code: 0x21 }
	'pagedown':       KeySpec{ code: 0x22 }
	'pgdn':           KeySpec{ code: 0x22 }
	'insert':         KeySpec{ code: 0x2d }
	'shift':          KeySpec{ code: 0xa0 }
	'shiftl':         KeySpec{ code: 0xa0 }
	'shift_l':        KeySpec{ code: 0xa0 }
	'left_shift':     KeySpec{ code: 0xa0 }
	'shiftr':         KeySpec{ code: 0xa1 }
	'shift_r':        KeySpec{ code: 0xa1 }
	'right_shift':    KeySpec{ code: 0xa1 }
	'ctrl':           KeySpec{ code: 0xa2 }
	'control':        KeySpec{ code: 0xa2 }
	'ctrll':          KeySpec{ code: 0xa2 }
	'ctrl_l':         KeySpec{ code: 0xa2 }
	'left_ctrl':      KeySpec{ code: 0xa2 }
	'ctrlr':          KeySpec{ code: 0xa3 }
	'ctrl_r':         KeySpec{ code: 0xa3 }
	'right_ctrl':     KeySpec{ code: 0xa3 }
	'alt':            KeySpec{ code: 0xa4 }
	'altl':           KeySpec{ code: 0xa4 }
	'alt_l':          KeySpec{ code: 0xa4 }
	'left_alt':       KeySpec{ code: 0xa4 }
	'altr':           KeySpec{ code: 0xa5 }
	'alt_r':          KeySpec{ code: 0xa5 }
	'altgr':          KeySpec{ code: 0xa5 }
	'right_alt':      KeySpec{ code: 0xa5 }
	'cmd':            KeySpec{ code: 0x5b }
	'command':        KeySpec{ code: 0x5b }
	'cmdl':           KeySpec{ code: 0x5b }
	'cmd_l':          KeySpec{ code: 0x5b }
	'left_win':       KeySpec{ code: 0x5b }
	'super':          KeySpec{ code: 0x5b }
	'meta':           KeySpec{ code: 0x5b }
	'win':            KeySpec{ code: 0x5b }
	'cmdr':           KeySpec{ code: 0x5c }
	'cmd_r':          KeySpec{ code: 0x5c }
	'right_win':      KeySpec{ code: 0x5c }
	'rwin':           KeySpec{ code: 0x5c }
	'capslock':       KeySpec{ code: 0x14 }
	'caps':           KeySpec{ code: 0x14 }
	'print':          KeySpec{ code: 0x2c }
	'printscreen':    KeySpec{ code: 0x2c }
	'menu':           KeySpec{ code: 0x5d }
	'num_lock':       KeySpec{ code: 0x90 }
	'scroll_lock':    KeySpec{ code: 0x91 }
	'pause':          KeySpec{ code: 0x13 }
	'pause_break':    KeySpec{ code: 0x13 }
	'f1':             KeySpec{ code: 0x70 }
	'f2':             KeySpec{ code: 0x71 }
	'f3':             KeySpec{ code: 0x72 }
	'f4':             KeySpec{ code: 0x73 }
	'f5':             KeySpec{ code: 0x74 }
	'f6':             KeySpec{ code: 0x75 }
	'f7':             KeySpec{ code: 0x76 }
	'f8':             KeySpec{ code: 0x77 }
	'f9':             KeySpec{ code: 0x78 }
	'f10':            KeySpec{ code: 0x79 }
	'f11':            KeySpec{ code: 0x7a }
	'f12':            KeySpec{ code: 0x7b }
	'f13':            KeySpec{ code: 0x7c }
	'f14':            KeySpec{ code: 0x7d }
	'f15':            KeySpec{ code: 0x7e }
	'f16':            KeySpec{ code: 0x7f }
	'f17':            KeySpec{ code: 0x80 }
	'f18':            KeySpec{ code: 0x81 }
	'f19':            KeySpec{ code: 0x82 }
	'f20':            KeySpec{ code: 0x83 }
	'f21':            KeySpec{ code: 0x84 }
	'f22':            KeySpec{ code: 0x85 }
	'f23':            KeySpec{ code: 0x86 }
	'f24':            KeySpec{ code: 0x87 }
	'num0':           KeySpec{ code: 0x60 }
	'num1':           KeySpec{ code: 0x61 }
	'num2':           KeySpec{ code: 0x62 }
	'num3':           KeySpec{ code: 0x63 }
	'num4':           KeySpec{ code: 0x64 }
	'num5':           KeySpec{ code: 0x65 }
	'num6':           KeySpec{ code: 0x66 }
	'num7':           KeySpec{ code: 0x67 }
	'num8':           KeySpec{ code: 0x68 }
	'num9':           KeySpec{ code: 0x69 }
	'num.':           KeySpec{ code: 0x6e }
	'num+':           KeySpec{ code: 0x6b }
	'num-':           KeySpec{ code: 0x6d }
	'num*':           KeySpec{ code: 0x6a }
	'num/':           KeySpec{ code: 0x6f }
	'num_enter':      KeySpec{ code: 0x0d }
	'num_clear':      KeySpec{ code: 0x0c }
	'num_equal':      KeySpec{ code: 0xbb }
	'numpad_0':       KeySpec{ code: 0x60 }
	'numpad_1':       KeySpec{ code: 0x61 }
	'numpad_2':       KeySpec{ code: 0x62 }
	'numpad_3':       KeySpec{ code: 0x63 }
	'numpad_4':       KeySpec{ code: 0x64 }
	'numpad_5':       KeySpec{ code: 0x65 }
	'numpad_6':       KeySpec{ code: 0x66 }
	'numpad_7':       KeySpec{ code: 0x67 }
	'numpad_8':       KeySpec{ code: 0x68 }
	'numpad_9':       KeySpec{ code: 0x69 }
	'numpad_lock':    KeySpec{ code: 0x90 }
	'audio_mute':     KeySpec{ code: 0xad }
	'audio_vol_down': KeySpec{ code: 0xae }
	'audio_vol_up':   KeySpec{ code: 0xaf }
	'audio_play':     KeySpec{ code: 0xb3 }
	'audio_pause':    KeySpec{ code: 0xb3 }
	'audio_stop':     KeySpec{ code: 0xb2 }
	'audio_prev':     KeySpec{ code: 0xb1 }
	'audio_next':     KeySpec{ code: 0xb0 }
}
