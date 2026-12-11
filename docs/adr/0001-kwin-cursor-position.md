# 0001: Keep the per-call KWin cursor script

## Status

Accepted.

## Context

`mouse_pos()` needs `workspace.cursorPos`, which KWin exposes only to KWin
scripts. A loaded KWin script cannot be invoked directly from another process:
`callDBus` is outbound only. A persistent bridge would therefore need either a
long-poll D-Bus method served by vrobot or a polling script, adding more state
and failure modes than the current request/response script.

`mouse_pos()` is called at the start of smooth movement and by relative helpers,
not once per animation frame.

## Decision

Keep one short-lived KWin script and one D-Bus callback per `mouse_pos()` call.
Do not build a persistent cursor bridge.

## Consequences

Each query creates a temporary script, a unique D-Bus name, and a D-Bus round
trip. Revisit this decision if KWin exposes a direct cursor-position API, or if
`mouse_pos()` becomes hot enough that the per-call cost matters.
