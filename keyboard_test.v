module vrobot

fn test_normalize_modifier_aliases() {
	assert normalize_modifier(' Control ') == 'ctrl'
	assert normalize_modifier('left_shift') == 'shift'
	assert normalize_modifier('right_shift') == 'shift_r'
	assert normalize_modifier('altgr') == 'alt_r'
	assert normalize_modifier('Command') == 'cmd'
	assert normalize_modifier('rwin') == 'cmd_r'
}

fn test_key_sequence_combination() {
	codes := key_sequence('c', ['ctrl'])
	key, _ := key_spec('c')
	assert codes.len == 2
	assert codes[0] == modifier_code('ctrl')
	assert codes[1] == key.code
}

fn test_key_sequence_implicit_shift() {
	codes := key_sequence('A', [])
	key, _ := key_spec('A')
	assert codes.len == 2
	assert codes[0] == modifier_code('shift')
	assert codes[1] == key.code
}

fn test_key_sequence_shifted_symbol() {
	codes := key_sequence('!', [])
	key, _ := key_spec('!')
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

fn test_common_named_keys_exist() {
	for name in ['esc', 'enter', 'tab', 'space', 'backspace', 'delete', 'insert', 'home', 'end',
		'pageup', 'pagedown', 'left', 'right', 'up', 'down', 'f1', 'f12', 'f24', 'num0', 'num9',
		'audio_mute', 'audio_vol_up', 'audio_next', 'right_shift', 'right_ctrl', 'right_alt',
		'right_win'] {
		spec, ok := key_spec(name)
		assert ok
		assert spec.code > 0
	}
}

fn test_printable_characters_exist() {
	for key in ['a', 'Z', '0', '!', '?', ' '] {
		_, ok := key_spec(key)
		assert ok
	}
	assert key_sequence(' ', []).len == 1
}

fn test_control_characters_exist() {
	for key in ['\t', '\n', '\r', '\b', '\x1b', '\x7f'] {
		_, ok := key_spec(key)
		assert ok
	}
}

fn test_has_modifier_family() {
	assert has_modifier(['shift_r'], 'shift')
	assert has_modifier(['ctrl'], 'ctrl')
	assert !has_modifier(['alt'], 'ctrl')
}
