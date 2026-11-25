# Device settings

`addons/dual_screen/settings/device_settings.tscn` (part of the addon).

**Shows:** pick the device profile and line the screens up: move the lines until they continue straight across the
hinge. Saved to `user://dual_screen.cfg`.

**Addon API:** `Screens.profiles()`, `use_profile()`, `set_layout(gap_mm, offset_mm)`, `save_profile()`.

**Performance:** both screens ON_CHANGE.
