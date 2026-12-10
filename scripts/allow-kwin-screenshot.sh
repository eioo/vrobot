#!/usr/bin/env bash
set -euo pipefail

if [ $# -gt 1 ]; then
	echo "usage: $0 [executable-or-source.v]" >&2
	exit 2
fi

arg="${1:-examples/smoke}"
case "$arg" in
*.v)
	src="$arg"
	exe="${arg%.v}"
	;;
*)
	exe="$arg"
	src="$arg.v"
	;;
esac

if [ ! -x "$exe" ] && [ -f "$src" ]; then
	command -v v >/dev/null 2>&1 || {
		echo "error: V compiler ('v') not found in PATH" >&2
		exit 1
	}
	v -o "$exe" "$src"
fi

[ -x "$exe" ] || {
	echo "error: $exe is not executable (build it first)" >&2
	exit 1
}

exe="$(realpath "$exe")"
hash="$(printf '%s' "$exe" | sha256sum | cut -c1-8)"
dir="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
file="$dir/vrobot-kwin-screenshot-$hash.desktop"

mkdir -p "$dir"
cat >"$file" <<EOF
[Desktop Entry]
Type=Application
Name=vrobot KWin screenshot permission
Exec="$exe"
NoDisplay=true
X-KDE-DBUS-Restricted-Interfaces=org.kde.KWin.ScreenShot2
EOF

command -v kbuildsycoca6 >/dev/null 2>&1 && timeout 20 kbuildsycoca6 >/dev/null 2>&1 || true

echo "authorized: $exe"
echo "desktop file: $file"
echo "remove with: rm '$file' && kbuildsycoca6"
