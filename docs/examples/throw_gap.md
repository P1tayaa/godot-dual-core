# Throw across the gap

`examples/throw_gap/throw_gap.gd`.

**Shows:** one 2D physics world in millimetres across both screens and the hinge gap. Grab the ball on either screen
and flick it up: it leaves the bottom screen, spends real time in the gap you cannot see, then enters the top screen.
The top label shows throw speed, peak height and gap crossing time. Tilt mode points gravity along the device's real
gravity.

**Addon API:** `DualScene.use_physical_world_2d()`, `screen_to_world()`, `Screens.profile` (`gap_mm`,
`rect_mm()`, `union_rect_mm()`), `Screens.layout_changed` (walls rebuilt after calibration), `WorldGrid`.

**Performance:** both screens redraw every frame only while the ball is awake; `sleeping_state_changed` switches them
to ON_CHANGE when it rests. Tested by `tests/test_throw_gap.gd` and `tests/test_performance.gd`.
