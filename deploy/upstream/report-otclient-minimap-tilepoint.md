# Upstream report: below zoom 0 the minimap's cross and flags can sit 1 px off the squares it draws (for the owner to post)

Written 2026-10-07 by client chat 3 (`deploy/CLIENT-BETA-CHAT-PROMPT.md` part G; the tracker's Phase 4 row "Finding:
below zoom 0 the minimap's cross and marks can sit a pixel off the squares", found by client chat 2's review of its c11).
**Not posted:** the owner posts it if they want to (GitHub, an issue on https://github.com/opentibiabr/otclient/issues,
from the owner's account, like #1841-#1844).
Checked against OTClient `main` on 2026-10-07: `Minimap::draw`, `getTilePoint`, `getTilePosition` and `calcMapRect` in
`src/client/minimap.cpp` are unchanged. **Found by reading the code:** the numbers below are the code's own arithmetic,
not measured on a screen. Not fixed in our exe (low: at most 1 px, below zoom 0 only; our c11 makes our static map follow
`draw`, so the cross and the flags can be off from both).

Everything below the line is the text to paste. Title:

> Minimap: below zoom 0, getTilePoint (position cross, flags) can be 1 px off from where draw() puts the same square

---

**Bug**

Below zoom 0 (`scale < 1`), `Minimap::draw` and `Minimap::getTilePoint` round a square's place on the screen in two
different ways.

`draw` rounds once, at the start of the 64 x 64 blocks, and then places each block's texture, so a square at map x lands
at (the same for y):

```cpp
// start = screenRect.topLeft() - (mapRect.topLeft() - blockOff) * scale - off;   (Point * float truncates)
x_draw = screenRect.left() - int((mapRect.left() - blockOff.x) * scale) - off.x + (x - blockOff.x) * scale
```

`getTilePoint`, which the position cross and the flags use (`getTileRect` centres on it), rounds the square's own
distance from the map's left edge:

```cpp
// posoff = (Point(pos.x, pos.y) - mapRect.topLeft()) * scale;
x_point = screenRect.left() + int((x - mapRect.left()) * scale) - off.x + int(1 * scale) / 2
```

With `a = mapRect.left() - blockOff.x` and `d = x - mapRect.left()`, the two differ by
`(a + d) * scale - int(a * scale) - int(d * scale)`. At `scale = 0.5`: 0 when `a` and `d` are both even, half a pixel
when one is odd, and a whole pixel when both are odd. Example: `mapRect.left() = 32001` (so `blockOff.x = 32000`,
`a = 1`) and the square `x = 32002` (`d = 1`): `draw` puts it at `screenRect.left() - off.x + 1`, `getTilePoint` at
`screenRect.left() - off.x + 0`. Smaller scales round more often. So, depending on where the camera is, the cross and the
flags sit up to 1 px beside the squares `draw` shows, and move by a pixel against the map as the player walks.

**Fix**

Anchor `getTilePoint` where `draw` anchors the blocks (and its inverse, `getTilePosition`, the same way):

```cpp
Point Minimap::getTilePoint(const Position& pos, const Rect& screenRect, const Position& mapCenter, const float scale)
{
    if (screenRect.isEmpty() || pos.z != mapCenter.z)
        return { -1 };

    const auto& mapRect = calcMapRect(screenRect, mapCenter, scale);
    const auto& blockOff = getBlockOffset(mapRect.topLeft());
    const auto& off = Point((mapRect.size() * scale).toPoint() - screenRect.size().toPoint()) / 2;
    const auto& start = screenRect.topLeft() - (mapRect.topLeft() - blockOff) * scale - off;
    return start + (Point(pos.x, pos.y) - blockOff) * scale + (Point(1) * scale) / 2;
}

// getTilePosition: the same start, then
//     const auto& pos2d = (point - start) / scale + blockOff;
```

At zoom 0 and above (`scale` 1, 2, 4, ...) both ways already agree (`getTilePoint` adds half a square there on purpose,
the same before and after), so only the zoomed-out views change.
