-- run.ps1's smoke test (the quality gate chat, 2026-10-15): the run reached /test on the server it named and got the
-- result line back. It changes nothing: no bot, no item, no key, nothing in the database. The check after a change to
-- run.ps1 or the /test harness (scripts\quality-gate.ps1 -ListServerTier names it):
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Server 2 -Seconds 10 qg_run_smoke
return function(t)
	t.check(t.player ~= nil, "the test runs for the god who sent /test")
	t.check(type(Game.getPlayers) == "function", "the engine's Game table is there")
	t.done()
end
