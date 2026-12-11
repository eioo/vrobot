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
		match r {
			`\n`, `\r` {
				tap_vk(0x0d)
				continue
			}
			`\t` {
				tap_vk(0x09)
				continue
			}
			`\b` {
				tap_vk(0x08)
				continue
			}
			`\x1b` {
				tap_vk(0x1b)
				continue
			}
			`\x7f` {
				tap_vk(0x2e)
				continue
			}
			else {}
		}

		if r <= 0xffff {
			send_unicode(u16(r))
			continue
		}
		value := u32(r) - 0x10000
		send_unicode(u16(0xd800 + (value >> 10)))
		send_unicode(u16(0xdc00 + (value & 0x3ff)))
	}
}

fn tap_vk(vk u16) {
	send_vk(vk, false)
	send_vk(vk, true)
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

fn platform_key_code(def KeyDef) int {
	return def.windows
}

fn platform_char_spec(r rune) (KeySpec, bool) {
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
	mut modifiers := []string{}
	if state & 0x01 != 0 {
		modifiers << 'shift'
	}
	if state & 0x02 != 0 {
		modifiers << 'ctrl'
	}
	if state & 0x04 != 0 {
		modifiers << 'alt'
	}
	return KeySpec{
		code:      int(value & 0xff)
		modifiers: modifiers
	}, true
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
