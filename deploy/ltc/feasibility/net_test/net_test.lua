-- HTTPS trust and size caps (test only: build-ltc.ps1 -TestMods, never shipped; client launch chat, 2026-10-04;
-- deploy/ltc/cxx/c2-https-trust.diff and c3-size-caps.diff; deploy/CLIENT-LAUNCH-RESEARCH.md 9: "our CA bundle works
-- without the system store; the local self-signed listener is refused; never a plain-HTTP request; an oversized
-- Content-Length is refused"). deploy/ltc/feasibility/net-test.ps1 starts the local servers, writes the steps into the
-- client folder's net-test-plan.json and reads what this mod writes into the settings folder's net-test-results.txt:
-- one line per step, "<name> err=<error or none> size=<bytes> ms=<time>"; then the client closes.
NetTest = {}

local lines = {}

local function fact(name, value)
	lines[#lines + 1] = name .. ' ' .. tostring(value)
	g_logger.warning('[FACTS] ' .. name .. ' ' .. tostring(value))
end

local function finish()
	fact('done', 1)
	pcall(g_resources.writeFileContents, '/net-test-results.txt', table.concat(lines, '\n') .. '\n')
	scheduleEvent(function() g_app.exit() end, 300)
end

local function oneWord(text)
	return (tostring(text):gsub('%s+', '_'))
end

-- one step: { name, kind = get | post | download | login, url, timeout, maxBytes, host, path, port }
local function run(step, done)
	local started = g_clock.millis()
	local answered = false
	local function report(err, size)
		if answered then
			return
		end
		answered = true
		fact(step.name, string.format('err=%s size=%s ms=%d', err and oneWord(err) or 'none', tostring(size), g_clock.millis() - started))
		addEvent(done)
	end
	-- a step that never answers is reported, never waited for
	scheduleEvent(function() report('no_answer', -1) end, ((step.timeout or 10) + 20) * 1000)
	if step.kind == 'get' then
		local op = g_http.get(step.url, step.timeout or 10, step.maxBytes or 0)
		HTTP.operations[op] = { type = 'get', url = step.url, callback = function(data, err)
			report(err, type(data) == 'string' and #data or -1)
		end }
	elseif step.kind == 'post' then
		local op = g_http.post(step.url, step.body or '{"type":"test"}', step.timeout or 10, true)
		HTTP.operations[op] = { type = 'post', url = step.url, callback = function(data, err)
			report(err, type(data) == 'string' and #data or -1)
		end }
	elseif step.kind == 'download' then
		local op = g_http.download(step.url, 'net-test.bin', step.timeout or 10, step.maxBytes or 0)
		HTTP.operations[op] = { type = 'download', url = step.url, file = 'net-test.bin', callback = function(path, checksum, err)
			local size = -1
			if not err then
				local ok, data = pcall(g_resources.readFileContents, '/downloads/net-test.bin')
				size = ok and #data or -2
			end
			report(err, size)
		end }
	elseif step.kind == 'login' then
		-- OTClient's C++ LoginHttp (our login goes over g_http): its answer comes to EnterGame.loginFailed/loginSuccess
		EnterGame = EnterGame or {}
		local oldFailed, oldSuccess = EnterGame.loginFailed, EnterGame.loginSuccess
		local function restore()
			EnterGame.loginFailed, EnterGame.loginSuccess = oldFailed, oldSuccess
		end
		EnterGame.loginFailed = function(_, message)
			restore()
			report('failed:' .. tostring(message), 0)
		end
		EnterGame.loginSuccess = function()
			restore()
			report(nil, 1)
		end
		NetTest.login = LoginHttp.create()
		NetTest.login:httpLogin(step.host, step.path, step.port, 'nobody@example.test', 'not-a-password', 7, false, '')
	else
		report('unknown_step', -1)
	end
end

function NetTest.init()
	scheduleEvent(function()
		-- (each step's timeout covers the transfer too, as during the updater's downloads)
		g_http.setEnableTimeOutOnReadWrite(true)
		local ok, plan = pcall(function() return json.decode(g_resources.readFileContents('/net-test-plan.json')) end)
		if not ok or type(plan) ~= 'table' then
			fact('plan', 'unreadable')
			finish()
			return
		end
		local i = 0
		local function nextStep()
			i = i + 1
			local step = plan[i]
			if not step then
				finish()
				return
			end
			run(step, nextStep)
		end
		nextStep()
	end, 4000)
end
