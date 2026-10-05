-- Run by deploy\tests\p2_vip_engine.ps1 after Bot Tester 1 logged out: takes the weapon proficiency p2_vip_engine gave
-- it out of its key-value store again (the weapon had none before; a weapon that had some keeps the test's gains, since
-- Lua would write the experience back as a double, which the engine reads as 0).
return function(t)
	local s = TibiaotVipEngineTest
	if not s or not s.weapon then
		t.log("nothing to put back")
		return t.done()
	end
	local scope = kv.scoped("player"):scoped(tostring(s.guid)):scoped("weapon-proficiency")
	if s.before == nil then
		scope:remove(tostring(s.weapon))
		t.check(scope:get(tostring(s.weapon)) == nil, "the test's proficiency for weapon " .. s.weapon .. " is gone again")
	else
		t.log("weapon " .. s.weapon .. " had proficiency before the test: its gains stay (test character)")
	end
	TibiaotVipEngineTest = nil
	t.done()
end
