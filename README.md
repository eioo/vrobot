# vrobot

Cross-platform desktop automation for the [V programming language](https://vlang.io).
Control the mouse and read screen information on Windows and KDE Plasma Wayland.

![V](https://img.shields.io/badge/V-0.5.3%2B-blue)
![Platforms](https://img.shields.io/badge/platforms-Windows%20%7C%20KDE%20Wayland-lightgrey)
![License](https://img.shields.io/badge/license-MIT-green)

## Overview

vrobot provides a small, dependency-free API for desktop automation:

- Read and move the cursor.
- Click, double-click, and drag with the left, right, or middle button.
- Animate mouse movement with 31 easing functions.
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
| Keyboard simulation | Planned | Planned |

## Platform support

| Platform | Status | Input | Screen |
| --- | --- | --- | --- |
| Windows 10/11 | Supported | Win32 (`mouse_event`, `SetCursorPos`) | GDI |
| KDE Plasma 6 Wayland | Supported | KWin EIS + libei | KWin ScreenShot2 |
| Other Wayland compositors | Not yet | — | — |
| Linux X11 | Not yet | — | — |

## Requirements

### Windows

No additional dependencies. The Win32 libraries are part of the operating
system.

### Linux (KDE Plasma 6 Wayland)

The Linux backend links against GLib/GIO and libei. Install the development
packages before building:

```sh
# Debian / Ubuntu
sudo apt install libei-dev libglib2.0-dev pkg-config

# Fedora
sudo dnf install libei-devel glib2-devel pkgconf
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

### Screen

| Function | Description |
| --- | --- |
| `screen_size() Size` | Returns the size of the largest screen in pixels. |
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
movement, clicks, `mouse_pos()`, `screen_size()`, and `screen_bounds()` work
without permission. `pixel_color()` and the locate functions require it.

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
- `screen_size()` returns the size of the largest output. Use `screen_bounds()`
  for the combined workspace. Mouse coordinates are global logical coordinates.
- `pixel_color()` and the locate functions capture a real KWin screenshot, so
  they are slower than the Windows GDI implementation. Prefer
  `locate_color_on_screen_in()` or `locate_image_on_screen_in()` when the search
  area is known.
- Image matching only finds images at their original scale. On HiDPI outputs,
  capture the template at the same scale as the screen.

## Testing

Unit tests run on any platform:

```sh
v test .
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
`--locate` require the KWin permission described above.

To test image matching, pass a template captured from the same screen:

```sh
VROBOT_TEST_IMAGE=/path/to/template.png ./scripts/test-wayland.sh --locate
```

## Roadmap

- [ ] Keyboard simulation and hooks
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
