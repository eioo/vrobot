module vrobot

fn require_key(name string) KeySpec {
	spec, status := key_spec(name)
	assert status == .found
	return spec
}

fn test_normalize_modifier_aliases() {
	assert normalize_modifier(' Control ') == 'ctrl'
	assert normalize_modifier('left_shift') == 'shift'
	assert normalize_modifier('right_shift') == 'shift_r'
	assert normalize_modifier('altgr') == 'alt_r'
	assert normalize_modifier('Command') == 'cmd'
	assert normalize_modifier('rwin') == 'cmd_r'
}

fn test_key_table_has_no_duplicate_names() {
	mut seen := map[string]bool{}
	for def in key_defs {
		assert !seen[def.name]
		seen[def.name] = true
		for alias in def.aliases {
			assert !seen[alias]
			seen[alias] = true
		}
	}
}

fn test_key_sequence_combination() {
	codes := key_sequence('c', ['ctrl'])
	key := require_key('c')
	assert codes.len == 2
	assert codes[0] == modifier_code('ctrl')
	assert codes[1] == key.code
}

fn test_key_sequence_implicit_shift() {
	codes := key_sequence('A', [])
	key := require_key('A')
	assert codes.len == 2
	assert codes[0] == modifier_code('shift')
	assert codes[1] == key.code
}

fn test_key_sequence_shifted_symbol() {
	codes := key_sequence('!', [])
	key := require_key('!')
	assert codes.len == 2
	assert codes[0] == modifier_code('shift')
	assert codes[1] == key.code
}

fn test_key_sequence_deduplicates_modifiers() {
	codes := key_sequence('a', ['ctrl', 'control'])
	assert codes.len == 2
	assert codes[0] == modifier_code('ctrl')
}

fn test_key_sequence_modifier_key() {
	codes := key_sequence('ctrl', [])
	assert codes.len == 1
	assert codes[0] == modifier_code('ctrl')
}

fn test_key_sequence_explicit_shift_side() {
	codes := key_sequence('a', ['right_shift'])
	assert codes.len == 2
	assert codes[0] == modifier_code('shift_r')

	shifted := key_sequence('!', ['right_shift'])
	assert shifted.len == 2
	assert shifted[0] == modifier_code('shift_r')
}

fn test_named_modifier_key() {
	codes := key_sequence('right_shift', [])
	assert codes.len == 1
	assert codes[0] == modifier_code('shift_r')
}

fn test_key_aliases_resolve_to_same_code() {
	assert require_key('escape').code == require_key('esc').code
	assert require_key('pgup').code == require_key('pageup').code
	assert require_key('pgdn').code == require_key('pagedown').code
	assert require_key('printscreen').code == require_key('print').code
	assert require_key('numpad_5').code == require_key('num5').code
	assert require_key('numlock').code == require_key('num_lock').code
	assert require_key('super').code == require_key('cmd').code
}

fn test_core_keys_supported() {
	for name in ['esc', 'enter', 'tab', 'space', 'backspace', 'delete', 'insert', 'home', 'end',
		'pageup', 'pagedown', 'left', 'right', 'up', 'down', 'f1', 'f12', 'f24', 'num0', 'num9',
		'audio_mute', 'audio_vol_up', 'audio_next', 'right_shift', 'right_ctrl', 'right_alt',
		'right_win'] {
		spec := require_key(name)
		assert spec.code > 0
	}
}

fn test_platform_only_key_status() {
	$if windows {
		_, status := key_spec('audio_rewind')
		assert status == .unsupported
	}
}

fn test_printable_characters_exist() {
	for key in ['a', 'Z', '0', '!', '?', ' '] {
		spec, status := key_spec(key)
		assert status == .found
		assert spec.code > 0
	}
	assert key_sequence(' ', []).len == 1
}

fn test_control_characters_exist() {
	for key in ['\t', '\n', '\r', '\b', '\x1b', '\x7f'] {
		spec, status := key_spec(key)
		assert status == .found
		assert spec.code > 0
	}
}

fn test_has_modifier_family() {
	assert has_modifier(['shift_r'], 'shift')
	assert has_modifier(['ctrl'], 'ctrl')
	assert !has_modifier(['alt'], 'ctrl')
}
