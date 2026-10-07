# Upstream report: a held Enter cancels the login it starts (for the owner to post)

Written 2026-10-06 by the client chat (deep check of the Lunaris Client, `deploy/CLIENT-DEEP-DIVE.md` part C, finding
18). ~~**Not posted:** the owner posts it if they want to (GitHub, an issue on https://github.com/opentibiabr/otclient/issues).~~
Posted: see below.
Checked against OTClient `main` on 2026-10-06: `UIWindow:onKeyPress` in `modules/corelib/ui/uiwindow.lua` is unchanged.
Our fix: `deploy/ltc/fixes/window-key-repeat.diff` (PATCHES "Lunaris Client").

**State (2026-10-07, client chat 2):** fixed in our client since c42d89c7. Still in OTClient's `main` on 2026-10-07
(the same `UIWindow:onKeyPress`, with no check for a held key's repeats).

**Posted (2026-10-07, client chat 2, with the owner's yes):** https://github.com/opentibiabr/otclient/issues/1844,
from the owner's GitHub account (the bug form: Priority Medium, Area Data, OS Windows).

Everything below the line is the text to paste. Title:

> corelib: UIWindow fires onEnter/onEscape on a held key's auto-repeats (a held Enter cancels the "Connecting" box)

---

**Bug**

Once a key has been held for half a second, `UIWidget::propagateOnKeyPress` passes its repeats (every ~30 ms) to
`onKeyPress` (`autoRepeatTicks >= m_autoRepeatDelay`, 500 by default), and `UIWindow:onKeyPress` fires `onEnter` and
`onEscape` without looking at `autoRepeatTicks`:

```lua
function UIWindow:onKeyPress(keyCode, keyboardModifiers)
    if keyboardModifiers == KeyboardNoModifier then
        if keyCode == KeyEnter then
            signalcall(self.onEnter, self)
        elseif keyCode == KeyEscape then
            signalcall(self.onEscape, self)
        end
    end
end
```

A login opens a "Connecting" box (`displayCancelBox`, whose Enter is Cancel). A player who presses Enter to log in and
keeps it down a moment longer cancels the login they just started, whenever the login takes more than half a second
(every login to a remote server): on the character list (`CharacterList` -> "Connecting to game server...") and on the
login screen (the HTTP login's "Your character list is being loaded"). Seen with a real client and real key messages
(Enter held 1.5 s, the login sent to a port that accepts and never answers): the box was gone after 0.5 s.

**Fix**

```lua
function UIWindow:onKeyPress(keyCode, keyboardModifiers, autoRepeatTicks)
    if (tonumber(autoRepeatTicks) or 0) > 0 then
        return false
    end
    if keyboardModifiers == KeyboardNoModifier then
        if keyCode == KeyEnter then
            signalcall(self.onEnter, self)
        elseif keyCode == KeyEscape then
            signalcall(self.onEscape, self)
        end
    end
end
```

(Message boxes are UIWindows, so this covers every box. Keys other than Enter and Escape are unchanged: the function
returned nothing for them before, and returns false now.)
