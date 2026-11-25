# Sprite stress

`examples/sprite_stress/sprite_stress.gd`.

**Shows:** 40 moving sprites per screen. Buttons switch the Android second screen transport (GL or READBACK) and the
bottom redraw mode. Labels show fps per screen once a second, and a `BENCH ...` line goes to logcat / stdout.

**Addon API:** `AndroidDisplay` (`Screens.get_node_or_null("AndroidDisplay")`, `open(transport)`, `frames_shown()`,
`frames_sent`), `set_redraw()`, `Screens.mode`.

**Performance:** the bench behind the GL transport decision in `docs/DECISIONS.md`. Read it with
`adb logcat | grep BENCH`.
