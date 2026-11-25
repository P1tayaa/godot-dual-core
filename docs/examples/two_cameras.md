# Two cameras

`examples/two_cameras/two_cameras.gd`.

**Shows:** one 3D world, two cameras. Chase view on top, orthographic map on the bottom. Tap the map: a ray from the
map camera hits the ground and the robot walks there. Stick / arrows steer relative to the chase camera or the map
(button or C / Y).

**Addon API:** `bottom_viewport.world_3d = top_viewport.find_world_3d()` (with `own_world_3d` the world is internal,
the `world_3d` property stays null), `Camera3D.project_ray_origin()` / `project_ray_normal()` on a touch position.

**Performance:** both viewports render the world every frame, so the shadow pass is paid twice: one orthogonal pass,
50 m range (the map camera is 30 m above the ground).
