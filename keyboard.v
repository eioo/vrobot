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
	code  int
	shift bool
	ctrl  bool
	alt   bool
}

fn key_sequence(key string, modifiers []string) []int {
	spec, ok := key_spec(key)
	if !ok {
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

	if spec.shift && !has_modifier(mods, 'shift') {
		mods << 'shift'
	}
	if spec.ctrl && !has_modifier(mods, 'ctrl') {
		mods << 'ctrl'
	}
	if spec.alt && !has_modifier(mods, 'alt') {
		mods << 'alt'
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

fn normalize_modifier(name string) string {
	return match name.trim_space().to_lower() {
		'ctrl', 'control', 'ctrl_l', 'ctrll', 'left_ctrl' { 'ctrl' }
		'ctrl_r', 'ctrlr', 'right_ctrl' { 'ctrl_r' }
		'shift', 'shift_l', 'shiftl', 'left_shift' { 'shift' }
		'shift_r', 'shiftr', 'right_shift' { 'shift_r' }
		'alt', 'alt_l', 'altl', 'left_alt' { 'alt' }
		'alt_r', 'altr', 'right_alt', 'altgr' { 'alt_r' }
		'cmd', 'command', 'cmd_l', 'cmdl', 'super', 'meta', 'win', 'left_win' { 'cmd' }
		'cmd_r', 'cmdr', 'right_win', 'rwin' { 'cmd_r' }
		else { name.trim_space().to_lower() }
	}
}

fn is_modifier(mod string) bool {
	return mod in ['ctrl', 'ctrl_r', 'shift', 'shift_r', 'alt', 'alt_r', 'cmd', 'cmd_r']
}

fn has_modifier(modifiers []string, family string) bool {
	for mod in modifiers {
		if mod == family || mod.starts_with(family + '_') {
			return true
		}
	}
	return false
}
