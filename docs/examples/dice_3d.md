# 3D dice

`examples/dice_3d/dice_3d.gd`, rules in `data/rules/dice_rules.gd`.

**Shows:** two physics d6 in a 3D tray on the top screen. Roll from the bottom screen: flick (direction and strength
from the swipe), A, or shake the device. Bottom shows the result and history.

**Addon API:** `set_redraw(Screen.TOP, ALWAYS)` while the dice roll, back to `ON_CHANGE` when they settle;
`request_redraw()` after label changes. `DiceRules.top_face()` is a pure rule with unit tests
(`tests/test_dice_rules.gd`).

**Performance:** the 3D screen costs nothing between rolls. One orthogonal shadow pass, 15 m range. Each die is 7
draw calls (box + 6 `Label3D`), see the TODO in `docs/PERFORMANCE.md`.
