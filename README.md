# vrobot

Cross-platform desktop automation for the [V programming language](https://vlang.io).
Control the mouse and keyboard and read screen information on Windows and KDE
Plasma Wayland.

![V](https://img.shields.io/badge/V-0.5.3%2B-blue)
![Platforms](https://img.shields.io/badge/platforms-Windows%20%7C%20KDE%20Wayland-lightgrey)
![License](https://img.shields.io/badge/license-MIT-green)

## Overview

vrobot provides a small API for desktop automation:

- Read and move the cursor.
- Click, double-click, and drag with the left, right, or middle button.
- Animate mouse movement with 31 easing functions.
- Press individual keys, key combinations, and type text.
- Read the screen size and the color of individual pixels.
- Find colors and images anywhere on the screen.

The Linux backend uses native KDE Plasma 6 protocols. It does **not** shell out
to `ydotool`, `xdotool`, or similar tools.

## Features

| Feature | Windows | KDE Plasma Wayland |
| --- | --- | --- |
| Mouse position | Yes | Yes |
| Absolute and relative movement | Yes | Yes |
| Smooth movement / easing | Yes | Yes |
| Clicks and drags | Yes | Yes |
| Screen size | Yes | Yes |
| Pixel color | Yes | Yes, requires KWin permission |
| Color and image search | Yes | Yes, requires KWin permission |
| Keyboard keys and combinations | Yes | Yes |
| Typing text | Yes | Yes |

## Platform support

| Platform | Status | Input | Screen |
| --- | --- | --- | --- |
| Windows 10/11 | Supported | Win32 (`mouse_event`, `SetCursorPos`, `SendInput`) | GDI |
| KDE Plasma 6 Wayland | Supported | KWin EIS + libei | KWin ScreenShot2 |
| Other Wayland compositors | Not yet | — | — |
| Linux X11 | Not yet | — | — |

## Requirements

### Windows

No additional dependencies. The Win32 libraries are part of the operating
system.

### Linux (KDE Plasma 6 Wayland)

The Linux backend links against GLib/GIO, libei, and libxkbcommon. Install the
development packages before building:

```sh
# Debian / Ubuntu
sudo apt install libei-dev libglib2.0-dev libxkbcommon-dev pkg-config

# Fedora
sudo dnf install libei-devel glib2-devel libxkbcommon-devel pkgconf
```

The module uses V's `#pkgconfig` directive, so no manual linker flags are
needed.

## Quick start

```v
import vrobot

fn main() {
	// Cursor position
	pos := vrobot.mouse_pos()
	println('Mouse position: ${pos.x}, ${pos.y}')

	// Screen information
	screen := vrobot.screen_size()
	println('Screen size: ${screen.width}x${screen.height}')

	color := vrobot.pixel_color(100, 100)
	println('Pixel color: (${color.r}, ${color.g}, ${color.b})')

	// Find a white pixel.
	target := vrobot.Color{
		r: 255
		g: 255
		b: 255
	}
	point := vrobot.locate_color_on_screen(target, 5) or {
		println('white pixel not found')
		return
	}
	println('White pixel: ${point.x}, ${point.y}')

	// Find an image (PNG or JPEG) anywhere on the screen.
	image_point := vrobot.locate_on_screen('button.png', 10) or {
		println('button not found')
		return
	}
	println('Button: ${image_point.x}, ${image_point.y}')

	// Move 100px right and down, then animate back.
	vrobot.move_mouse(pos.x + 100, pos.y + 100)
	vrobot.move_mouse_smooth_rel(-100, -100, 500, 'ease_in_out_quad')

	// Drag from the current position to (150, 150).
	vrobot.move_mouse(100, 100)
	vrobot.drag(150, 150)

	// Keyboard input.
	vrobot.type_text('Hello, World!')
	vrobot.press_key('a', 'ctrl')
	vrobot.press_key('enter')
}
```

Valid mouse buttons are `left`, `right`, and `middle`.

## API

### Mouse

| Function | Description |
| --- | --- |
| `mouse_pos() Point` | Returns the current cursor position. |
| `move_mouse(x int, y int)` | Moves the cursor to `(x, y)`. |
| `move_mouse_rel(offset_x int, offset_y int)` | Moves the cursor by an offset. |
| `move_mouse_smooth(x int, y int, duration_ms int, tween string)` | Moves the cursor over `duration_ms` using a named tween. |
| `move_mouse_smooth_rel(offset_x int, offset_y int, duration_ms int, tween string)` | Smoothly moves the cursor by an offset. |
| `click(button string)` | Presses and releases a mouse button. |
| `double_click(button string)` | Performs two consecutive clicks. |
| `drag(x int, y int)` | Holds the left button while moving to `(x, y)`. |
| `drag_rel(offset_x int, offset_y int)` | Holds the left button while moving by an offset. |

### Keyboard

| Function | Description |
| --- | --- |
| `press_key(key string, modifiers ...string)` | Taps a key while holding optional modifiers. |
| `key_down(key string, modifiers ...string)` | Holds a key and its modifiers down. |
| `key_up(key string, modifiers ...string)` | Releases a key and its modifiers. |
| `type_text(text string)` | Types a string. |

`press_key` and `key_down` accept named keys such as `a`, `enter`, `tab`,
`esc`, `backspace`, `delete`, `insert`, `home`, `end`, `pageup`, `pagedown`,
`left`, `right`, `up`, `down`, `space`, `f1` through `f24`, numpad keys, and
media keys. Single ASCII printable characters work too, including uppercase
letters and shifted symbols. Use `type_text` for arbitrary Unicode.

Modifiers are `ctrl`, `shift`, `alt`, and `cmd` (the Windows/Super key). Use
`ctrl_r`, `shift_r`, `alt_r`, or `cmd_r` for the right-hand variants. Modifiers
can be passed directly or as extra strings:

```v
vrobot.press_key('c', 'ctrl')          // Ctrl+C
vrobot.press_key('t', 'ctrl', 'shift') // Ctrl+Shift+T
vrobot.press_key('A')                  // Shift+A
vrobot.press_key('enter')

vrobot.key_down('shift')
vrobot.key_down('a')
vrobot.key_up('a')
vrobot.key_up('shift')
```

Shifted symbol keys on Linux follow the US layout. Use `type_text` when the
active layout maps a symbol differently.

`type_text` is layout-aware and supports Unicode. On Linux it uses the EIS text
device when the compositor provides one and otherwise types through the active
XKB keymap. On Windows it sends Unicode `SendInput` events. Newline, tab,
backspace, and Escape are sent as key presses. Use `press_key` for other named
keys.

### Screen

| Function | Description |
| --- | --- |
| `screen_size() Size` | Returns the largest output on Linux and the primary screen on Windows, in pixels. |
| `screen_bounds() Rect` | Returns the combined bounds of all screens. |
| `pixel_color(x int, y int) Color` | Returns the color of the pixel at `(x, y)`. |

### Locating colors and images

`tolerance` is the maximum difference per RGB channel, from `0` to `255`.
Color searches return the first matching pixel in row-major order. Image
searches return the top-left corner of the first match. Image files can be PNG
or JPEG; fully transparent template pixels are ignored. A missing or
undecodable image file causes a panic.

| Function | Description |
| --- | --- |
| `locate_on_screen(target LocateTarget, tolerance int) ?Point` | Finds a `Color` or image path on the combined screen. |
| `locate_on_screen_in(region Rect, target LocateTarget, tolerance int) ?Point` | Finds a `Color` or image path inside a region. |
| `locate_color_on_screen(color Color, tolerance int) ?Point` | Finds a color anywhere on the screen. |
| `locate_color_on_screen_in(region Rect, color Color, tolerance int) ?Point` | Finds a color inside a region. |
| `locate_image_on_screen(path string, tolerance int) ?Point` | Finds an image anywhere on the screen. |
| `locate_image_on_screen_in(region Rect, path string, tolerance int) ?Point` | Finds an image inside a region. |

Use the optional return value to handle a missing match:

```v
if point := vrobot.locate_image_on_screen('icon.png', 8) {
	println('found at ${point.x}, ${point.y}')
}
```

### Types

| Type | Fields |
| --- | --- |
| `Point` | `x int`, `y int` |
| `Rect` | `x int`, `y int`, `width int`, `height int` |
| `Size` | `width int`, `height int` |
| `Color` | `r int`, `g int`, `b int` |
| `LocateTarget` | `Color` or `string` (image path) |

## Easing functions

The `tween` argument of `move_mouse_smooth` and `move_mouse_smooth_rel` accepts:

`linear`, `ease_in_quad`, `ease_out_quad`, `ease_in_out_quad`,
`ease_in_cubic`, `ease_out_cubic`, `ease_in_out_cubic`,
`ease_in_quart`, `ease_out_quart`, `ease_in_out_quart`,
`ease_in_quint`, `ease_out_quint`, `ease_in_out_quint`,
`ease_in_sine`, `ease_out_sine`, `ease_in_out_sine`,
`ease_in_expo`, `ease_out_expo`, `ease_in_out_expo`,
`ease_in_circ`, `ease_out_circ`, `ease_in_out_circ`,
`ease_in_elastic`, `ease_out_elastic`, `ease_in_out_elastic`,
`ease_in_back`, `ease_out_back`, `ease_in_out_back`,
`ease_in_bounce`, `ease_out_bounce`, `ease_in_out_bounce`.

Preview the curves at [easings.net](https://easings.net/). An unknown tween
name causes a panic.

## Linux notes

### KWin screenshot permission

KWin restricts `org.kde.KWin.ScreenShot2` to authorized executables. Cursor
movement, clicks, keyboard input, `mouse_pos()`, `screen_size()`, and
`screen_bounds()` work without permission. `pixel_color()` and the locate
functions require it.

Create a desktop file whose `Exec` points to the executable that uses vrobot:

```ini
[Desktop Entry]
Type=Application
Name=vrobot app
Exec="/absolute/path/to/your/app"
NoDisplay=true
X-KDE-DBUS-Restricted-Interfaces=org.kde.KWin.ScreenShot2
```

For the repository's smoke test this is automated:

```sh
./scripts/allow-kwin-screenshot.sh examples/smoke
```

The script builds the executable if needed, writes the desktop file under
`~/.local/share/applications/`, and refreshes KDE's service cache with
`kbuildsycoca6`. No KWin restart is required.

### Limitations

- Input injection uses KWin's EIS endpoint. GNOME, wlroots compositors, and X11
  use different protocols and are not supported yet.
- Keyboard text typing follows the active layout. On older KWin versions
  without the EIS text capability, vrobot types through the keyboard keymap;
  characters missing from that layout, or only reachable through a fifth-level
  modifier, cannot be typed.
- `screen_size()` returns the size of the largest output. Use `screen_bounds()`
  for the combined workspace. Mouse coordinates are global logical coordinates.
- `pixel_color()` and the locate functions capture a real KWin screenshot, so
  they are slower than the Windows GDI implementation. Prefer
  `locate_color_on_screen_in()` or `locate_image_on_screen_in()` when the search
  area is known.
- Image matching only finds images at their original scale. On HiDPI outputs,
  capture the template at the same scale as the screen.
- Screenshot decoding supports the QImage formats KWin currently emits:
  RGB32/ARGB32, RGB888, RGBX8888/RGBA8888, and Grayscale8. Other formats fail
  with a clear error instead of producing wrong colors.

## Testing

Unit tests run on any platform:

```sh
v test .
```

The screenshot decoder has a small C test suite:

```sh
./scripts/test-c.sh
```

The Linux smoke test checks screen size, cursor movement, and optionally pixel
color and clicking:

```sh
./scripts/test-wayland.sh           # unit tests + cursor move/position
./scripts/test-wayland.sh --click   # also test a left click
./scripts/test-wayland.sh --pixel   # also test pixel_color
./scripts/test-wayland.sh --locate  # also locate the pixel under the cursor
```

The smoke test moves the cursor by 20 pixels and restores it. `--pixel` and
`--locate` require the KWin permission described above. Keyboard injection is
not part of the smoke script because it types into the focused window; test it
manually in a text editor.

To test image matching, pass a template captured from the same screen:

```sh
VROBOT_TEST_IMAGE=/path/to/template.png ./scripts/test-wayland.sh --locate
```

## Roadmap

- [ ] Global keyboard hooks
- [ ] GNOME Wayland support
- [ ] wlroots Wayland support (Sway, Hyprland, ...)
- [ ] Linux X11 support
- [ ] Multi-scale image matching for HiDPI outputs

Contributions are welcome.

## License

MIT. See [LICENSE](LICENSE).

## Credits

Thanks to the V team and the V community.

Inspired by [robotgo](https://github.com/go-vgo/robotgo) and
[pyautogui](https://github.com/asweigart/pyautogui).
