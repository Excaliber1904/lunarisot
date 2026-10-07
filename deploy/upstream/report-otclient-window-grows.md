# Upstream report: on Windows the window comes back 1 px larger at every start (for the owner to post)

Written 2026-10-06 by the client chat (deep check of the Lunaris Client, `deploy/CLIENT-DEEP-DIVE.md` part C, finding
16). ~~**Not posted:** the owner posts it if they want to (GitHub, an issue on https://github.com/opentibiabr/otclient/issues).~~
Posted: see below.
Checked against OTClient `main` on 2026-10-06: `WIN32Window::getClientRect` in `src/framework/platform/win32window.cpp`
is unchanged. ~~Not fixed in our exe yet (D65: C++ only where truly necessary; low): the one-line fix below goes in with
the next C++ change to the client (LAUNCH-PLAN, Phase 4).~~

**State (2026-10-07, client chat 2):** fixed in our exe by `deploy/ltc/cxx/c9-window-client-rect.diff` (the owner's OK
under D65: "yes we need to fix these"; commit in PATCHES "Lunaris Client"), tested by
`deploy/ltc/feasibility/window-run.ps1`: the old exe came back at 1264 x 761, 1265 x 762, 1266 x 763, 1267 x 764 and,
after maximize and restore, 1269 x 766; ours at 1264 x 761 every time. Still in OTClient's `main` on 2026-10-07 (the
same `getClientRect`). Also seen there, not in this report: `getWindowRect`'s own branch makes the same conversion
(nothing calls it), and `resize()` takes `getClientRect().topLeft()`, which is always 0,0 (client coordinates), so a
`resize` alone moves the window's inside to the screen's corner (`startup.lua` hides it: it calls `move` after).

**Posted (2026-10-07, client chat 2, with the owner's yes):** https://github.com/opentibiabr/otclient/issues/1841,
from the owner's GitHub account (the bug form: Priority Low, Area Source, OS Windows).

Everything below the line is the text to paste. Title:

> Windows: the window grows by 1 px in width and height at every start (getClientRect treats RECT's exclusive edges as inclusive)

---

**Bug**

`modules/startup/startup.lua` restores the saved window with `g_window.resize(size)` and then `g_window.move(pos)`. On
Windows, `WIN32Window::move` takes the window's current size from `getClientRect()`:

```cpp
Rect WIN32Window::getClientRect() const
{
    if (m_window) {
        RECT clientRect = { 0,0,0,0 };
        GetClientRect(m_window, &clientRect);
        return Rect(Point(clientRect.left, clientRect.top), Point(clientRect.right, clientRect.bottom));
    }
    return Rect(m_position, m_size);
}
```

A Windows `RECT`'s right and bottom are exclusive, but `Rect(Point, Point)` takes them as inclusive (`width()` is
`x2 - x1 + 1`), so `getClientRect().size()` is 1 px too large each way. `move()` passes that size through
`adjustWindowRect` (whose input and output conversions cancel each other) to `MoveWindow`, so the client area grows by
1 px in width and height, and that size is what `startup.lua` saves at exit (`getUnmaximizedSize`). Every start adds
1 px; a player who always plays maximized gets a larger window each time they un-maximize. Seen with a real client:
closed at 1264 x 761, started again at 1265 x 762 (and 1020 x 644 -> 1021 x 645).

**Fix**

```cpp
return Rect(clientRect.left, clientRect.top, clientRect.right - clientRect.left, clientRect.bottom - clientRect.top);
```

(`Rect(x, y, width, height)`). `getClientRect()` has three users in that file: `move()` (fixed by this), `resize()`
(uses only `topLeft()`, unchanged) and `getWindowRect()`'s fallback when there is no window yet.
