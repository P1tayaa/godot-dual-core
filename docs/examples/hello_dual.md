# Hello dual

`examples/hello_dual/hello_dual.tscn`, no script.

**Shows:** the smallest `DualScene`. One label per screen, Q / Select swaps the screens, H / Start goes back to the
launcher.

**Addon API:** `DualScene` (inherit `dual_scene.tscn`, put nodes under `%TopViewport` and `%BottomViewport`),
`top_redraw` / `bottom_redraw = ON_CHANGE`, the global `swap_screens` and `home` actions handled by `Screens`.

**Performance:** both screens ON_CHANGE: nothing is drawn while nothing changes.
