# 3D scene

`examples/scene_3d/scene_3d.gd`.

**Shows:** a lit 3D stress scene on the top screen: 10 to 800 tori as separate nodes (one draw call each) or one
MultiMesh (one draw call), shadows and spin on or off. The bottom shows count, draw calls and fps once a second.

**Addon API:** `bottom_redraw = ON_CHANGE` refreshed by a Timer with `request_redraw(Screen.BOTTOM)`.

**Performance:** the place to see on the device what node count, MultiMesh and shadows cost. `_process` runs only
while spin is on. One orthogonal shadow pass, 40 m range.
