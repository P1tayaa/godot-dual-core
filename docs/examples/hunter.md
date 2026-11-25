# Hunter (3D + 2D)

`examples/hunter/` (`hunter.gd`, `hunter_radar.gd`).

**Shows:** a Metroid Prime Hunters layout. First person 3D on top, a 2D radar on the bottom that is also the aim pad.
Tap to fire, left stick / arrows to move. Toggles pick what aims, in any mix: the bottom pad, a drag on the top
screen, the gyroscope (mapped to screen axes for the RG DS), the right stick. Pillars and walls block the player and
the shots.

**Addon API:** a 3D world in `%TopViewport` with 2D UI in `%BottomViewport`, touch on both screens through
`gui_input`, `top_viewport.find_world_3d()` for ray queries, `bottom_redraw = ON_CHANGE` with `request_redraw()`.

**Performance:** pillars are one MultiMesh (bodies stay separate, collision only). The radar redraws, and the bottom
screen draws, only on a frame where the player moved or turned or a target fell. Tests: `tests/test_hunter.gd`,
`tests/test_performance.gd`.
