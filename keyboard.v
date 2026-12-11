module vrobot

import time

// press_key taps a key. Extra arguments hold modifier keys while the key is
// pressed, so `press_key('c', 'ctrl')` sends Ctrl+C.
pub fn press_key(key string, modifiers ...string) {
	codes := key_sequence(key, modifiers)
	key_code := codes[codes.len - 1]

	for i in 0 .. codes.len - 1 {
		keyboard_key(codes[i], true)
	}
	keyboard_key(key_code, true)
	time.sleep(10 * time.millisecond)
	keyboard_key(key_code, false)
	for i := codes.len - 2; i >= 0; i-- {
		keyboard_key(codes[i], false)
	}
}

// key_down holds a key down. Modifiers are pressed before the key and remain
// held until a matching key_up call.
pub fn key_down(key string, modifiers ...string) {
	for code in key_sequence(key, modifiers) {
		keyboard_key(code, true)
	}
}

// key_up releases a key. Pass the same modifiers as the matching key_down call;
// they are released in reverse order after the key.
pub fn key_up(key string, modifiers ...string) {
	codes := key_sequence(key, modifiers)
	for i := codes.len - 1; i >= 0; i-- {
		keyboard_key(codes[i], false)
	}
}

// type_text types a string. On Linux the active XKB keymap is used when the
// compositor has no EIS text device; on Windows Unicode input is used.
pub fn type_text(text string) {
	if text == '' {
		return
	}
	type_text_platform(text)
}

struct KeySpec {
	code      int
	modifiers []string
}

enum KeyStatus {
	found
	unknown
	unsupported
}

fn key_sequence(key string, modifiers []string) []int {
	spec, status := key_spec(key)
	if status == .unsupported {
		panic('vrobot: key is not supported on this platform: ${key}')
	}
	if status != .found {
		panic('vrobot: unknown key: ${key}')
	}

	mut mods := []string{}
	for raw in modifiers {
		mod := normalize_modifier(raw)
		if !is_modifier(mod) {
			panic('vrobot: unknown modifier: ${raw}')
		}
		mods << mod
	}

	for implicit in spec.modifiers {
		if !has_modifier(mods, implicit) {
			mods << implicit
		}
	}

	mut codes := []int{}
	for mod in mods {
		code := modifier_code(mod)
		if code !in codes {
			codes << code
		}
	}

	// The key itself must be last so key_up releases it before its modifiers.
	if spec.code in codes {
		codes = codes.filter(it != spec.code)
	}
	codes << spec.code
	return codes
}

fn key_spec(key string) (KeySpec, KeyStatus) {
	runes := key.runes()
	if runes.len == 1 {
		return char_key_spec(runes[0])
	}

	raw := key.trim_space()
	if raw == '' {
		return KeySpec{}, .unknown
	}

	raw_runes := raw.runes()
	if raw_runes.len == 1 {
		return char_key_spec(raw_runes[0])
	}

	def := find_key(raw.to_lower()) or { return KeySpec{}, .unknown }
	code := platform_key_code(def)
	if code <= 0 {
		return KeySpec{}, .unsupported
	}
	return KeySpec{
		code:      code
		modifiers: def.modifiers
	}, .found
}

fn char_key_spec(r rune) (KeySpec, KeyStatus) {
	spec, ok := platform_char_spec(r)
	if !ok {
		return KeySpec{}, .unknown
	}
	return spec, .found
}

fn normalize_modifier(name string) string {
	raw := name.trim_space().to_lower()
	if def := find_key(raw) {
		if def.modifier {
			return def.name
		}
	}
	return raw
}

fn is_modifier(mod string) bool {
	def := find_key(mod) or { return false }
	return def.modifier
}

fn modifier_code(mod string) int {
	def := find_key(mod) or { panic('vrobot: unknown modifier: ${mod}') }
	code := platform_key_code(def)
	if code <= 0 {
		panic('vrobot: modifier is not supported on this platform: ${mod}')
	}
	return code
}

fn has_modifier(modifiers []string, family string) bool {
	for mod in modifiers {
		if mod == family || mod.starts_with(family + '_') {
			return true
		}
	}
	return false
}
