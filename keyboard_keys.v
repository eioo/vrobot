module vrobot

// KeyDef is the canonical description of a named key. The platform code is
// zero when the key does not exist on that platform.
struct KeyDef {
	name      string
	aliases   []string
	linux     int
	windows   int
	modifiers []string
	modifier  bool
}

// key_defs is the single source of truth for named keys, aliases, and
// modifier aliases. Keep it sorted by category: modifiers, editing keys,
// navigation, function keys, numpad, media, and platform-only keys.
const key_defs = [
	KeyDef{
		name:     'ctrl'
		aliases:  ['control', 'ctrl_l', 'ctrll', 'left_ctrl']
		linux:    29
		windows:  0xa2
		modifier: true
	},
	KeyDef{
		name:     'ctrl_r'
		aliases:  ['ctrlr', 'right_ctrl']
		linux:    97
		windows:  0xa3
		modifier: true
	},
	KeyDef{
		name:     'shift'
		aliases:  ['shift_l', 'shiftl', 'left_shift']
		linux:    42
		windows:  0xa0
		modifier: true
	},
	KeyDef{
		name:     'shift_r'
		aliases:  ['shiftr', 'right_shift']
		linux:    54
		windows:  0xa1
		modifier: true
	},
	KeyDef{
		name:     'alt'
		aliases:  ['alt_l', 'altl', 'left_alt']
		linux:    56
		windows:  0xa4
		modifier: true
	},
	KeyDef{
		name:     'alt_r'
		aliases:  ['altr', 'altgr', 'right_alt']
		linux:    100
		windows:  0xa5
		modifier: true
	},
	KeyDef{
		name:     'cmd'
		aliases:  ['command', 'cmd_l', 'cmdl', 'left_win', 'super', 'meta', 'win']
		linux:    125
		windows:  0x5b
		modifier: true
	},
	KeyDef{
		name:     'cmd_r'
		aliases:  ['cmdr', 'right_win', 'rwin']
		linux:    126
		windows:  0x5c
		modifier: true
	},
	KeyDef{
		name:    'esc'
		aliases: ['escape']
		linux:   1
		windows: 0x1b
	},
	KeyDef{
		name:    'backspace'
		linux:   14
		windows: 0x08
	},
	KeyDef{
		name:    'tab'
		linux:   15
		windows: 0x09
	},
	KeyDef{
		name:    'enter'
		aliases: ['return']
		linux:   28
		windows: 0x0d
	},
	KeyDef{
		name:    'space'
		linux:   57
		windows: 0x20
	},
	KeyDef{
		name:    'capslock'
		aliases: ['caps']
		linux:   58
		windows: 0x14
	},
	KeyDef{
		name:    'home'
		linux:   102
		windows: 0x24
	},
	KeyDef{
		name:    'up'
		linux:   103
		windows: 0x26
	},
	KeyDef{
		name:    'pageup'
		aliases: ['pgup']
		linux:   104
		windows: 0x21
	},
	KeyDef{
		name:    'left'
		linux:   105
		windows: 0x25
	},
	KeyDef{
		name:    'right'
		linux:   106
		windows: 0x27
	},
	KeyDef{
		name:    'end'
		linux:   107
		windows: 0x23
	},
	KeyDef{
		name:    'down'
		linux:   108
		windows: 0x28
	},
	KeyDef{
		name:    'pagedown'
		aliases: ['pgdn']
		linux:   109
		windows: 0x22
	},
	KeyDef{
		name:    'insert'
		linux:   110
		windows: 0x2d
	},
	KeyDef{
		name:    'delete'
		linux:   111
		windows: 0x2e
	},
	KeyDef{
		name:    'f1'
		linux:   59
		windows: 0x70
	},
	KeyDef{
		name:    'f2'
		linux:   60
		windows: 0x71
	},
	KeyDef{
		name:    'f3'
		linux:   61
		windows: 0x72
	},
	KeyDef{
		name:    'f4'
		linux:   62
		windows: 0x73
	},
	KeyDef{
		name:    'f5'
		linux:   63
		windows: 0x74
	},
	KeyDef{
		name:    'f6'
		linux:   64
		windows: 0x75
	},
	KeyDef{
		name:    'f7'
		linux:   65
		windows: 0x76
	},
	KeyDef{
		name:    'f8'
		linux:   66
		windows: 0x77
	},
	KeyDef{
		name:    'f9'
		linux:   67
		windows: 0x78
	},
	KeyDef{
		name:    'f10'
		linux:   68
		windows: 0x79
	},
	KeyDef{
		name:    'f11'
		linux:   87
		windows: 0x7a
	},
	KeyDef{
		name:    'f12'
		linux:   88
		windows: 0x7b
	},
	KeyDef{
		name:    'f13'
		linux:   183
		windows: 0x7c
	},
	KeyDef{
		name:    'f14'
		linux:   184
		windows: 0x7d
	},
	KeyDef{
		name:    'f15'
		linux:   185
		windows: 0x7e
	},
	KeyDef{
		name:    'f16'
		linux:   186
		windows: 0x7f
	},
	KeyDef{
		name:    'f17'
		linux:   187
		windows: 0x80
	},
	KeyDef{
		name:    'f18'
		linux:   188
		windows: 0x81
	},
	KeyDef{
		name:    'f19'
		linux:   189
		windows: 0x82
	},
	KeyDef{
		name:    'f20'
		linux:   190
		windows: 0x83
	},
	KeyDef{
		name:    'f21'
		linux:   191
		windows: 0x84
	},
	KeyDef{
		name:    'f22'
		linux:   192
		windows: 0x85
	},
	KeyDef{
		name:    'f23'
		linux:   193
		windows: 0x86
	},
	KeyDef{
		name:    'f24'
		linux:   194
		windows: 0x87
	},
	KeyDef{
		name:    'num_lock'
		aliases: ['numlock', 'numpad_lock']
		linux:   69
		windows: 0x90
	},
	KeyDef{
		name:    'num/'
		linux:   98
		windows: 0x6f
	},
	KeyDef{
		name:    'num*'
		linux:   55
		windows: 0x6a
	},
	KeyDef{
		name:    'num-'
		linux:   74
		windows: 0x6d
	},
	KeyDef{
		name:    'num+'
		linux:   78
		windows: 0x6b
	},
	KeyDef{
		name:    'num_enter'
		linux:   96
		windows: 0x0d
	},
	KeyDef{
		name:    'num.'
		aliases: ['num_dot']
		linux:   83
		windows: 0x6e
	},
	KeyDef{
		name:    'num_clear'
		linux:   69
		windows: 0x0c
	},
	KeyDef{
		name:    'num_equal'
		linux:   117
		windows: 0xbb
	},
	KeyDef{
		name:    'num0'
		aliases: ['numpad_0']
		linux:   82
		windows: 0x60
	},
	KeyDef{
		name:    'num1'
		aliases: ['numpad_1']
		linux:   79
		windows: 0x61
	},
	KeyDef{
		name:    'num2'
		aliases: ['numpad_2']
		linux:   80
		windows: 0x62
	},
	KeyDef{
		name:    'num3'
		aliases: ['numpad_3']
		linux:   81
		windows: 0x63
	},
	KeyDef{
		name:    'num4'
		aliases: ['numpad_4']
		linux:   75
		windows: 0x64
	},
	KeyDef{
		name:    'num5'
		aliases: ['numpad_5']
		linux:   76
		windows: 0x65
	},
	KeyDef{
		name:    'num6'
		aliases: ['numpad_6']
		linux:   77
		windows: 0x66
	},
	KeyDef{
		name:    'num7'
		aliases: ['numpad_7']
		linux:   71
		windows: 0x67
	},
	KeyDef{
		name:    'num8'
		aliases: ['numpad_8']
		linux:   72
		windows: 0x68
	},
	KeyDef{
		name:    'num9'
		aliases: ['numpad_9']
		linux:   73
		windows: 0x69
	},
	KeyDef{
		name:    'print'
		aliases: ['printscreen']
		linux:   99
		windows: 0x2c
	},
	KeyDef{
		name:    'scroll_lock'
		linux:   70
		windows: 0x91
	},
	KeyDef{
		name:    'pause'
		aliases: ['pause_break']
		linux:   119
		windows: 0x13
	},
	KeyDef{
		name:    'menu'
		linux:   127
		windows: 0x5d
	},
	KeyDef{
		name:    'audio_mute'
		linux:   113
		windows: 0xad
	},
	KeyDef{
		name:    'audio_vol_down'
		linux:   114
		windows: 0xae
	},
	KeyDef{
		name:    'audio_vol_up'
		linux:   115
		windows: 0xaf
	},
	KeyDef{
		name:    'audio_play'
		linux:   164
		windows: 0xb3
	},
	KeyDef{
		name:    'audio_stop'
		linux:   166
		windows: 0xb2
	},
	KeyDef{
		name:    'audio_pause'
		linux:   164
		windows: 0xb3
	},
	KeyDef{
		name:    'audio_prev'
		linux:   165
		windows: 0xb1
	},
	KeyDef{
		name:    'audio_next'
		linux:   163
		windows: 0xb0
	},
	KeyDef{
		name:  'audio_rewind'
		linux: 168
	},
	KeyDef{
		name:  'audio_forward'
		linux: 208
	},
	KeyDef{
		name:  'audio_repeat'
		linux: 439
	},
	KeyDef{
		name:  'audio_random'
		linux: 410
	},
	KeyDef{
		name:  'lights_mon_up'
		linux: 225
	},
	KeyDef{
		name:  'lights_mon_down'
		linux: 224
	},
	KeyDef{
		name:  'lights_kbd_toggle'
		linux: 228
	},
	KeyDef{
		name:  'lights_kbd_up'
		linux: 230
	},
	KeyDef{
		name:  'lights_kbd_down'
		linux: 229
	},
]!

fn find_key(name string) ?KeyDef {
	for def in key_defs {
		if def.name == name {
			return def
		}
		for alias in def.aliases {
			if alias == name {
				return def
			}
		}
	}
	return none
}
