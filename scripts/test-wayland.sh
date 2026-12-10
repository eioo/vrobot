#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

command -v v >/dev/null 2>&1 || {
	echo "error: V compiler ('v') not found in PATH" >&2
	exit 1
}

pixel=0
locate=0
click=0
for arg in "$@"; do
	case "$arg" in
	--pixel) pixel=1 ;;
	--locate) locate=1 ;;
	--click) click=1 ;;
	*)
		echo "usage: $0 [--pixel] [--locate] [--click]" >&2
		exit 2
		;;
	esac
done

if [ "${XDG_SESSION_TYPE:-}" != "wayland" ]; then
	echo "warning: XDG_SESSION_TYPE is not 'wayland'"
fi

echo "== unit tests =="
v test .

echo "== Wayland smoke test =="
VROBOT_TEST_PIXEL="$pixel" VROBOT_TEST_LOCATE="$locate" VROBOT_TEST_CLICK="$click" v run examples/smoke.v
