# Shader stress

`examples/shader_stress/` (`shader_stress.gd`, `fractal.gdshader`).

**Shows:** an animated Mandelbrot fragment shader on each screen. The buttons set the iterations per pixel of each
screen separately (4 to 1024): raise them until the device drops frames, and see what one screen costs against the
other.

**Addon API:** a `ColorRect` with a `ShaderMaterial` per viewport, both screens ALWAYS.

**Performance:** a GPU fill test, the CPU does nothing per frame (no `_process`).
