# Performance

The target is the Anbernic RG DS: a weak ARM CPU, a Mali GPU, two 640x480 screens drawn at 320x240 base size, Godot's
Compatibility renderer. Every example has to hold 60 fps there with room to spare for a real game.

## Measuring

```bash
godot --headless --fixed-fps 60 --path . --script res://tools/bench.gd                 # every example
godot --headless --fixed-fps 60 --path . --script res://tools/bench.gd -- --only=hunter --ticks=1200
godot --headless --path . --script res://addons/dual_screen/testing/run_tests.gd -- --only=performance
```

`tools/bench.gd` opens each launcher example, warms up 30 frames, presses `ui_accept` once (rolls the dice, fires in
Hunter), then runs 600 physics ticks. `--fixed-fps 60` gives one physics step per frame as fast as the CPU allows, so
a frame's wall time is its whole CPU cost.

Headless uses the dummy renderer: no GPU work and no draw calls. So the bench reports two kinds of numbers:

- **CPU, measured:** frame time (median and 95th percentile), the physics part of the frame, objects created per frame.
- **GPU load, counted:** visible meshes (about one draw call each in the Compatibility renderer, a MultiMesh is one),
  visible canvas items, shadow casting lights, viewports set to redraw every frame (`UPDATE_ALWAYS`), nodes that run
  `_process` or `_physics_process`.

Desktop microseconds are not RG DS microseconds (expect 10x or more on the device). Compare rows and runs against each
other, on the same machine. Real fps on the device: the Scene3D, Shader stress and Sprite stress examples show it, and
Sprite stress logs `BENCH ...` lines to logcat.

`tests/test_performance.gd` checks the rules below that do not depend on the machine.

## Before and after (2026-11-25)

Linux desktop, Godot 4.7.2, headless. Best median of three interleaved runs (other programs were loading the machine).

| Example | frame µs before | frame µs after | meshes | nodes | ALWAYS viewports |
|---|---|---|---|---|---|
| hunter | 55 | 17 | 25 -> 10 | 107 -> 92 | 2 -> 1 |
| throw_gap (ball at rest) | 10 | 11 | 0 | 30 | 2 -> 0 |
| dice_3d | 15 | 15 | 16 | 47 | 1 |
| scene_3d (50 tori, spin on) | 15 | 17 | 51 | 75 | 1 |
| two_cameras | 11 | 12 | 7 | 25 | 2 |
| input_test | 23 | 24 | 0 | 21 | 2 |
| sprite_stress | 32 | 36 | 0 | 101 | 2 |
| shader_stress | 7 | 8 | 0 | 20 | 2 |
| hello_dual | 7 | 8 | 0 | 13 | 0 |
| device_settings | 8 | 9 | 0 | 31 | 0 |

Differences of 1 to 4 µs are noise. No example creates objects every frame, before or after.

Changes that do not show headless (GPU side, reasoned, to confirm on the device):

- **Shadows:** dice_3d, scene_3d and two_cameras used the default directional shadow mode, PSSM with 4 splits: the
  shadow casters are drawn 4 extra times per viewport per frame. Two cameras draws shadows in both viewports, so 8.
  They now use one orthogonal pass with a range that just covers the scene (15, 40 and 50 m). The shadow atlas is
  1024 on mobile (2048 on desktop) instead of 2048 / 4096: plenty for a 320x240 view.
- **Hunter bottom screen:** ON_CHANGE now, so the radar screen is drawn only on frames where something on it changed.
- **Throw gap:** both screens stop redrawing while the ball sleeps.

## Rules learned

1. **A static screen must cost nothing.** Use `Redraw.ON_CHANGE` and call `request_redraw()` when code changes it.
   Input already triggers a redraw. Switch to `ALWAYS` only while something moves (dice rolling, ball awake), and drive
   the switch with a signal (`sleeping_state_changed`), not a poll.
2. **Redraw a custom `_draw()` only when its data changed.** The Hunter radar called `queue_redraw()` every frame;
   gating it on "moved, turned, or a target fell" took the example from 55 to 17 µs per frame.
3. **Many copies of one mesh: one MultiMesh.** Physics bodies can stay separate nodes without a mesh each. 16 pillars
   went from 16 draw calls to 1.
4. **One directional shadow pass, short range.** `directional_shadow_mode = ORTHOGONAL` and
   `directional_shadow_max_distance` set to the scene's size. Each extra viewport that sees the light pays the shadow
   pass again.
5. **No `_process` that does nothing.** `set_process(false)` when a mode makes it idle (Scene3D with spin off).
6. **No per-frame allocations.** Build meshes, materials, shapes and textures once in `_ready()`; reuse arrays with
   `clear()`. The bench column "new objects/frame" and `test_no_example_allocates_objects_every_frame` watch this.
7. **Measure after warm-up.** The first second of a 3D scene on the RG DS is shader compilation (16 to 23 fps).
8. **Setting `RigidBody.sleeping` from code emits no `sleeping_state_changed`.** Update anything that follows the
   signal by hand when you wake a body yourself.
9. **Changing a space's gravity does not wake sleeping bodies.** Keep the body awake (`can_sleep = false`) while
   gravity follows the device.

## TODO

- Dice: each die is a box plus 6 `Label3D` faces, 14 draw calls for two dice. One textured cube mesh per die (a face
  atlas) would be 2. Needs new art, so left for the examples pass.
- Two cameras: the map screen could go ON_CHANGE while the robot stands still.
- Run `tools/bench.gd` on the RG DS itself (headless export or an in-game bench mode) for device numbers.
