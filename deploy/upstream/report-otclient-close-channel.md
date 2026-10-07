# Upstream report: closing a channel whose tab is gone raises a Lua error (for the owner to post)

Written 2026-10-06 by the client chat (deep check of the Lunaris Client, `deploy/CLIENT-DEEP-DIVE.md` part C). ~~**Not
posted:** the owner posts it if they want to (GitHub, an issue on https://github.com/opentibiabr/otclient/issues).~~
Posted: see below.
Checked against OTClient `main` on 2026-10-06: `onCloseChannel` in `modules/game_console/console.lua` is unchanged. Our
fix: `deploy/ltc/fixes/party-channel-close.diff` (PATCHES "Lunaris Client").

**State (2026-10-07, client chat 2):** fixed in our client since 4e7bb160. Still in OTClient's `main` on 2026-10-07
(`tab.channelId` read outside the `if tab`).

**Posted (2026-10-07, client chat 2, with the owner's yes):** https://github.com/opentibiabr/otclient/issues/1843,
from the owner's GitHub account (the bug form: Priority Low, Area Data, OS Windows).

Everything below the line is the text to paste. Title:

> game_console: onCloseChannel indexes a nil tab (Lua error when the server closes a channel whose tab is gone)

---

**Bug**

```lua
local channel = channels[channelId]
if channel then
    local tab = getTab(channel)
    if tab then
        consoleTabBar:removeTab(tab)
    end
    for k, v in pairs(channels) do
        if (k == tab.channelId) then   -- tab can be nil here
            channels[k] = nil
        end
    end
end
```

When the server closes a channel and its tab is no longer there, `tab.channelId` raises "attempt to index local 'tab'
(a nil value)", and the channel also stays in `channels`. We saw it with a real client at "Leave Party" while the Party
tab had been opened from the channel list (15.11 protocol, Canary server).

**Fix**

```lua
local channel = channels[channelId]
if channel then
    local tab = getTab(channel)
    if tab then
        consoleTabBar:removeTab(tab)
    end
    channels[channelId] = nil
end
```
