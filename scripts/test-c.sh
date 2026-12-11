#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

compiler="${CC:-cc}"
binary="$(mktemp /tmp/vrobot-image-test.XXXXXX)"
trap 'rm -f "$binary"' EXIT

"$compiler" -std=c11 -Wall -Wextra -Werror -I c \
	c/vrobot_image.c c/tests/test_image.c -o "$binary"
"$binary"
