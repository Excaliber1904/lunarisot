# Tool: a helper dot-sourced by p2_vip.ps1 and p2_vip_perks.ps1 (not a test of its own).
# The VIP tests' bots, put back as they were (the second quality backlog chat, 2026-10-15; finding (10) of "Findings
# (the quality backlog chat, 2026-10-15)", lesson L06): p2_vip.ps1 and p2_vip_perks.ps1 dot-source this file. Before a
# run, Save-VipBotState reads what the tests change on each bot (its account's VIP time, VIP days bought and coins; its
# position, level, experience, skills and their tries, magic level; every key-value row of the character and of its
# account, by value) and writes it to a state file first; Restore-VipBotState writes those exact values back (rows the
# run added go, changed ones get their old value and time back) and removes the file. A run stopped before its put-back
# leaves the file, and the next run of either test puts that state back first (Restore-PendingVipBotState).
# The values are copied, not compared by hash (bot_snapshot.php keeps hashes, so it can tell a change but not undo it).
# Needs a function Invoke-Sql([string]$query) in the caller (the tests' own, with the server's database), and the bots
# logged out (run.ps1 logs them out at its end; the callers wait for the save).

$VipBotPlayerColumns = @('posx', 'posy', 'posz', 'level', 'experience', 'maglevel', 'manaspent',
	'skill_fist', 'skill_fist_tries', 'skill_club', 'skill_club_tries', 'skill_sword', 'skill_sword_tries',
	'skill_axe', 'skill_axe_tries', 'skill_dist', 'skill_dist_tries', 'skill_shielding', 'skill_shielding_tries',
	'skill_fishing', 'skill_fishing_tries')
$VipBotAccountColumns = @('vip_until', 'vip_days_bought', 'coins', 'coins_transferable')

function Get-VipBotStateFile([string]$name, [int]$server) {
	$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
	$dir = Join-Path $root "logs\server$server"
	if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force $dir | Out-Null }
	Join-Path $dir "$name-botstate.json"
}

function ConvertTo-SqlString([string]$text) {
	"'" + $text.Replace('\', '\\').Replace("'", "''") + "'"
}

# reads the bots' state; every value as the database gives it (numbers as text, blobs as hex)
function Read-VipBotState([string[]]$bots) {
	$state = @()
	foreach ($bot in $bots) {
		$columns = @($VipBotPlayerColumns | ForEach-Object { 'p.`' + $_ + '`' }) + @($VipBotAccountColumns | ForEach-Object { 'a.`' + $_ + '`' })
		$row = Invoke-Sql ("SELECT p.id, p.account_id, " + ($columns -join ', ') + " FROM players p JOIN accounts a ON a.id = p.account_id WHERE p.name = " + (ConvertTo-SqlString $bot))
		if (-not $row) { throw "$bot not found (setup\bot-accounts.local.sql)" }
		$v = @($row -split "`t")
		if ($v.Count -ne 2 + $VipBotPlayerColumns.Count + $VipBotAccountColumns.Count) { throw "unexpected row for $bot" }
		$player = [ordered]@{}
		for ($i = 0; $i -lt $VipBotPlayerColumns.Count; $i++) { $player[$VipBotPlayerColumns[$i]] = $v[2 + $i] }
		$account = [ordered]@{}
		for ($i = 0; $i -lt $VipBotAccountColumns.Count; $i++) { $account[$VipBotAccountColumns[$i]] = $v[2 + $VipBotPlayerColumns.Count + $i] }
		$kv = [ordered]@{}
		foreach ($line in @(Invoke-Sql "SELECT key_name, ``timestamp``, HEX(``value``) FROM kv_store WHERE key_name LIKE 'player.$($v[0]).%' OR key_name LIKE 'account.$($v[1]).%' ORDER BY key_name")) {
			if (-not $line) { continue }
			$k = @($line -split "`t")
			$kv[$k[0]] = @{ timestamp = $k[1]; hex = $k[2] }
		}
		$state += [pscustomobject]@{ name = $bot; id = [int]$v[0]; account = [int]$v[1]; player = $player; accountRow = $account; kv = $kv }
	}
	$state
}

function Save-VipBotState([string]$name, [int]$server, [string[]]$bots) {
	$file = Get-VipBotStateFile $name $server
	$state = Read-VipBotState $bots
	# (written before the run: a run stopped half-way leaves it for the next one; read back, so the run puts back exactly
	# what the file holds)
	[IO.File]::WriteAllText($file, (ConvertTo-Json -InputObject @($state) -Depth 6))
	Get-Content $file -Raw | ConvertFrom-Json
}

function Restore-VipBotState($state) {
	foreach ($bot in @($state)) {
		$sets = @()
		foreach ($p in $bot.player.PSObject.Properties) { $sets += "``$($p.Name)`` = $([long]$p.Value)" }
		Invoke-Sql "UPDATE players SET $($sets -join ', ') WHERE id = $([int]$bot.id)" | Out-Null
		$sets = @()
		foreach ($p in $bot.accountRow.PSObject.Properties) { $sets += "``$($p.Name)`` = $([long]$p.Value)" }
		Invoke-Sql "UPDATE accounts SET $($sets -join ', ') WHERE id = $([int]$bot.account)" | Out-Null
		$saved = @{}
		foreach ($p in $bot.kv.PSObject.Properties) { $saved[$p.Name] = $p.Value }
		foreach ($line in @(Invoke-Sql "SELECT key_name FROM kv_store WHERE key_name LIKE 'player.$([int]$bot.id).%' OR key_name LIKE 'account.$([int]$bot.account).%'")) {
			if ($line -and -not $saved.ContainsKey($line)) {
				Invoke-Sql "DELETE FROM kv_store WHERE key_name = $(ConvertTo-SqlString $line)" | Out-Null
			}
		}
		foreach ($k in $saved.Keys) {
			$hex = [string]$saved[$k].hex
			if ($hex -notmatch '^[0-9A-Fa-f]*$') { throw "bad saved value for $k" }
			$value = if ($hex) { "UNHEX('$hex')" } else { "''" }
			Invoke-Sql "REPLACE INTO kv_store (key_name, ``timestamp``, ``value``) VALUES ($(ConvertTo-SqlString $k), $([long]$saved[$k].timestamp), $value)" | Out-Null
		}
	}
}

# the state files left by runs of the VIP tests that stopped before their put-back: put them back first
function Restore-PendingVipBotState([int]$server) {
	foreach ($name in @('p2_vip', 'p2_vip_perks')) {
		$file = Get-VipBotStateFile $name $server
		if (Test-Path $file) {
			Write-Host "putting back the bots' state a stopped run left ($file)"
			Restore-VipBotState (Get-Content $file -Raw | ConvertFrom-Json)
			Remove-Item $file
		}
	}
}

function Complete-VipBotState([string]$name, [int]$server, $state) {
	Restore-VipBotState $state
	$file = Get-VipBotStateFile $name $server
	if (Test-Path $file) { Remove-Item $file }
}
