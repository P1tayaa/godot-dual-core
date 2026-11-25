# Changelog

## Unreleased

### Added

- `tools/bench.gd`: headless benchmark of every example (frame time, physics time, nodes, objects per frame,
  meshes, canvas items, shadow lights, viewports redrawing every frame).
- `tests/test_performance.gd`: no per-frame object growth, one short shadow pass, Hunter radar idle, Throw gap rest,
  Scene3D idle.
- `docs/PERFORMANCE.md`, `docs/README.md` (index), one page per example in `docs/examples/`.

### Changed

- Hunter: the 16 pillars are one MultiMesh (25 to 10 meshes); the radar and the bottom screen (now ON_CHANGE) redraw
  only when the player moves or turns or a target falls. Desktop bench: 55 to 17 µs per frame.
- Throw gap: both screens drop to ON_CHANGE while the ball sleeps. The ball stays awake in tilt mode (changing the
  space's gravity did not wake it).
- Dice, 3D scene, Two cameras: directional shadows use one orthogonal pass with a range fitted to the scene instead
  of 4 PSSM splits. Shadow atlas 1024 on mobile, 2048 on desktop.
- Scene3D: `_process` runs only while spin is on.
- Examples: typed access to unique nodes (`%Name as Type`).
