# Input test

`examples/input_test/` (`input_test.gd`, `touch_canvas.gd`).

**Shows:** touches on both screens (one circle per finger, multitouch), gamepad buttons and axes, accelerometer,
gyroscope, gravity, vibration. Use it first on a new device.

**Addon API:** touch arrives as `InputEventScreenTouch` / `InputEventScreenDrag` in each viewport's `gui_input`,
whichever layout is active (stacked, two windows, Android second display). `TouchCanvas.touches_changed` is a signal
to the scene.

**Performance:** polls the gamepad and sensors every frame on purpose (it is a diagnostic screen), both screens ALWAYS.
Not a pattern for games: read input through actions and events.
