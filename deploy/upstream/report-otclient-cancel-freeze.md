# Upstream report: cancelling a game login while it connects freezes OTClient (for the owner to post)

Written 2026-10-05 by the client chat (deep check of the Lunaris Client, `deploy/CLIENT-DEEP-DIVE.md` part C). ~~**Not
posted:** the owner posts it if they want to (GitHub, as an issue on https://github.com/opentibiabr/otclient/issues).~~
Posted: see below.
Checked against OTClient `main` on 2026-10-05: `Connection::connect` still captures `this`
(`src/framework/net/connection.cpp`, the same lines as in release 4.1). Our fix: `deploy/ltc/cxx/c8-connect-lifetime.diff`
(PATCHES "Lunaris Client"); our test: `deploy/ltc/feasibility/deep-run.ps1 -Part cancel` (`deep_test/deep_cancel.lua`).

**State (2026-10-07, client chat 2):** fixed in our exe since c50d3c51 (c8). Still in OTClient's `main` on 2026-10-07
(`Connection::connect` captures `this` in both lambdas). Two related points since, also still in `main`, fixed in our
exe by `deploy/ltc/cxx/c10-protocol-reconnect-closes.diff`: `Protocol::connect` replaces its connection without
closing it, and `Connection::onConnect` has no check that the connection was closed meanwhile (a connect that
completes after a close reaches `set_option` on a closed socket, which throws inside the network poll).

**Posted (2026-10-07, client chat 2, with the owner's yes):** https://github.com/opentibiabr/otclient/issues/1842,
from the owner's GitHub account (the bug form: Priority High, Area Source, OS Windows).

Everything below the line is the text to paste. Title:

> Cancelling a game login while it connects can freeze the client (Connection::connect captures a raw `this`)

---

**Bug**

`Connection::connect` gives its two handlers a raw pointer:

```cpp
m_resolver.async_resolve(query, [this](auto&& error, auto&& endpointIterator) {
    onResolve(std::move(error), std::move(endpointIterator));
});
...
m_readTimer.async_wait([this](auto&& error) {
    onTimeout(std::move(error));
});
```

Every other handler in the file keeps the connection alive with `[capture0 = asConnection()]`. When a login is cancelled
while it is still resolving (`g_game.cancelLogin()` -> `processDisconnect()` -> the protocol and its `Connection` are
destroyed), the resolver's handler still runs later from `g_ioService.poll()` and calls `onResolve` on the destroyed
object. When the lookup had already found the address, `onResolve` calls `internal_connect`, which calls
`asConnection()` (`shared_from_this`) on the dead object and throws.

Since 4.1 the network poll runs in `GraphicalApplication::poll()` inside the task submitted to `g_asyncDispatcher` in
`GraphicalApplication::run` (the task that also runs all Lua and events). The exception ends that task: the thread pool
keeps the exception in the future (only `mapThread.wait()` at exit would see it), every worker goes idle, and the client
shows its last picture forever. Windows still says the window responds, nothing is logged, and closing the window does
nothing (closing goes through Lua).

**How to reproduce**

From Lua at the login screen (no server needed, a port nobody listens on is enough):

```lua
g_game.loginWorld('a', '', 'w', '127.0.0.1', 7999, 'c', '', '')
g_game.cancelLogin()
```

A few rounds of this (a cancel in the same event and in the next one) freeze the client every time for us (Windows,
OpenGL release build). Players reach it by pressing Cancel on "Connecting to game server..." while a slow DNS lookup
runs, or with a held Enter key (the key's repeats reach the "Connecting" box, whose Enter is Cancel).

**Fix**

```diff
-    m_resolver.async_resolve(query, [this](auto&& error, auto&& endpointIterator) {
-        onResolve(std::move(error), std::move(endpointIterator));
+    m_resolver.async_resolve(query, [capture0 = asConnection()](auto&& error, auto&& endpointIterator) {
+        capture0->onResolve(std::move(error), std::move(endpointIterator));
     });
 ...
-    m_readTimer.async_wait([this](auto&& error) {
-        onTimeout(std::move(error));
+    m_readTimer.async_wait([capture0 = asConnection()](auto&& error) {
+        capture0->onTimeout(std::move(error));
     });
 ...
 void Connection::onResolve(...)
 {
     m_readTimer.cancel();
-    if (error == asio::error::operation_aborted)
+    if (error == asio::error::operation_aborted || !m_connecting)
         return;
```

(The `!m_connecting` check keeps an answer that arrives after `close()` from starting a connection.) With it, 24 rounds
of login + cancel at once, in the next event and after 5, 20 and 60 ms leave the client running.

A second, separate point for the maintainers: an exception that escapes `poll()` ends the client's whole Lua/event task
without a word. A `try`/`catch` around the loop's `poll()` that logs the exception would at least make such bugs visible.
