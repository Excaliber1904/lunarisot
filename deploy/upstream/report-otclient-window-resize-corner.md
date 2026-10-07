# Upstream report: on Windows, `g_window.resize()` moves the window's inside to the screen's top-left corner (for the owner to post)

Written 2026-10-07 by client chat 3 (`deploy/CLIENT-BETA-CHAT-PROMPT.md` part G; the tracker's Phase 4 row "Finding:
OTClient's `WIN32Window::resize` puts the window's inside at the screen's 0,0", found by client chat 2's review of its
c9). **Not posted:** the owner posts it if they want to (GitHub, an issue on https://github.com/opentibiabr/otclient/issues,
from the owner's account, like #1841-#1844).
Checked against OTClient `main` on 2026-10-07: `WIN32Window::resize` in `src/framework/platform/win32window.cpp` is
unchanged. **Seen with a real client** (2026-10-07, our exe, whose `resize` is upstream's; a scratch test mod put the
window's inside at 200,150, then called `g_window.resize` with 100 x 80 more): before, position 200,150 and size
1020 x 644; 1.5 s after, position 0,0 and size 1120 x 724 (`g_window.getPosition()`, which `WM_MOVE` sets). Not fixed in
our exe (D65; players don't see it: `startup.lua` moves the window right after it resizes it).

Everything below the line is the text to paste. Title:

> Windows: g_window.resize() moves the window's client area to the screen's top-left corner (resize starts from getClientRect().topLeft(), which is always 0,0)

---

**Bug**

`WIN32Window::resize` builds the new client rectangle from the current client rectangle's top-left corner:

```cpp
const Rect clientRect(getClientRect().topLeft(), size);
const auto& windowRect = adjustWindowRect(clientRect);
MoveWindow(m_window, windowRect.x(), windowRect.y(), windowRect.width(), windowRect.height(), TRUE);
```

`getClientRect()` returns what Windows' `GetClientRect` gives, and that is in client coordinates: its left and top are
always 0. So the new client rectangle starts at the screen's 0,0, `adjustWindowRect` turns it into a window rectangle
with negative x and y (the frame and the title bar), and `MoveWindow` puts the window there. After `g_window.resize(size)`
the window's inside sits in the screen's top-left corner, with its title bar above the screen. `modules/startup/startup.lua`
calls `g_window.move(pos)` right after `g_window.resize(size)` when it restores the saved window, so it doesn't show at
startup; any other `g_window.resize()` (a module, a mod, the terminal) moves the window.

Seen with a real client: the window's inside at 200,150 (1020 x 644); after `g_window.resize({ width = 1120, height = 724 })`
it is at 0,0 (1120 x 724), as `g_window.getPosition()` reports.

**Fix**

Keep the window where it is: `WM_MOVE` already keeps the client area's top-left corner in screen coordinates in
`m_position`:

```cpp
const Rect clientRect(m_position, size);
```

(Related: #1841, where `getClientRect()` is also 1 px too large each way; `move()` uses its size.)
