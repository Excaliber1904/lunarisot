# One test run per server at a time (the quality gate chat, 2026-10-15; finding (169) of P0-H1: two run.ps1 on one server
# break both, and the rule alone did not stop it). Dot-source it, then:
#   $lease = Enter-RunLease -Server 1 [-WaitSeconds 60]     takes server 1's lease (waits, then refuses)
#   Exit-RunLease $lease                                    gives it back (in a finally)
# The lease is the file logs\run-lease-server<N>.json: the holder's process id and start time, and when it took it
# (never a command line: bot.php's hold passwords). A lease whose process is gone, or is another process now, is free.
# A run started by the holder (its children inherit TIBIAOT_RUN_LEASE_<N>) runs inside the holder's lease: an outer
# runner (a regression, a suite) that takes the lease for its whole run keeps others out between its run.ps1 calls.
# A named mutex makes the check-and-take one step between two processes. Its test: deploy\tests\tools_run_lease.php.

function Get-RunLeasePath([int]$Server, [string]$Root) {
	return Join-Path $Root "logs\run-lease-server$Server.json"
}

# the lease file's holder, when that process is still the one that took it; $null otherwise
function Get-RunLeaseHolder([string]$Path) {
	if (-not (Test-Path -LiteralPath $Path)) { return $null }
	try {
		$l = [IO.File]::ReadAllText($Path) | ConvertFrom-Json
	} catch {
		return $null
	}
	$p = Get-Process -Id ([int]$l.pid) -ErrorAction SilentlyContinue
	if (-not $p) { return $null }
	$started = try { $p.StartTime.ToUniversalTime().ToString('o') } catch { '' }
	if ($started -ne $l.started) { return $null }
	return $l
}

function Enter-RunLease([int]$Server, [string]$Root = (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)), [int]$WaitSeconds = 60) {
	$path = Get-RunLeasePath $Server $Root
	$var = "TIBIAOT_RUN_LEASE_$Server"
	$me = Get-Process -Id $PID
	$mine = "$PID@$($me.StartTime.ToUniversalTime().ToString('o'))"
	$deadline = (Get-Date).AddSeconds($WaitSeconds)
	$mutex = New-Object System.Threading.Mutex($false, "Local\LunarisOT-run-lease-$Server")
	try {
		while ($true) {
			$got = $false
			try { $got = $mutex.WaitOne(10000) } catch [System.Threading.AbandonedMutexException] { $got = $true }
			if (-not $got) { throw "the lease of server $Server could not be checked (its mutex stayed held)" }
			try {
				$holder = Get-RunLeaseHolder $path
				# inside the lease of a run that started this one (its environment came down to us)
				$inherited = [Environment]::GetEnvironmentVariable($var, 'Process')
				if ($holder -and $inherited -and $inherited -eq "$($holder.pid)@$($holder.started)") {
					return @{ Path = $path; Inherited = $true; Var = $var }
				}
				if (-not $holder) {
					$lease = [ordered]@{ pid = $PID; started = $me.StartTime.ToUniversalTime().ToString('o'); at = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss') }
					New-Item -ItemType Directory -Force (Split-Path -Parent $path) | Out-Null
					[IO.File]::WriteAllText($path, ($lease | ConvertTo-Json -Compress), (New-Object Text.UTF8Encoding $false))
					[Environment]::SetEnvironmentVariable($var, $mine, 'Process')
					return @{ Path = $path; Inherited = $false; Var = $var }
				}
			} finally {
				$mutex.ReleaseMutex()
			}
			if ((Get-Date) -ge $deadline) {
				throw "server $Server is in use by another test run since $($holder.at) (process $($holder.pid)): one run at a time per server (CLAUDE.md section 4); try again when it ends"
			}
			Start-Sleep -Seconds 2
		}
	} finally {
		$mutex.Dispose()
	}
}

function Exit-RunLease($Lease) {
	if (-not $Lease -or $Lease.Inherited) { return }
	$holder = Get-RunLeaseHolder $Lease.Path
	if ($holder -and [int]$holder.pid -eq $PID) { Remove-Item -LiteralPath $Lease.Path -Force -ErrorAction SilentlyContinue }
	[Environment]::SetEnvironmentVariable($Lease.Var, $null, 'Process')
}
