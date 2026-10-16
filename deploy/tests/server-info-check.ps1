# Checks that deploy/SERVER-INFO.md states the rates and rules that are really configured: every stage of
# server/data/stages.lua and the key values of deploy/config-settings.lua.
#   powershell -ExecutionPolicy Bypass -File deploy\tests\server-info-check.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$info = [IO.File]::ReadAllText("$R\deploy\SERVER-INFO.md")
$stages = [IO.File]::ReadAllText("$R\server\data\stages.lua")
$settings = [IO.File]::ReadAllText("$R\deploy\config-settings.lua")
$loyaltyDays = [int][regex]::Match([IO.File]::ReadAllText("$R\server\data\libs\systems\loyalty.lua"), '(?m)^\s*daysPerPoint\s*=\s*(\d+)').Groups[1].Value
$failed = 0
function Check([bool]$ok, [string]$text) { if ($ok) { Write-Host "PASS $text" } else { Write-Host "FAIL $text"; $script:failed++ } }
function Setting([string]$key) { [regex]::Match($settings, "(?m)^$key\s*=\s*(.+?)\s*$").Groups[1].Value.Trim('"') }
function Rate([string]$m) { if ($m -match '^\d+$') { "x$m" } else { "x$m" } }

foreach ($table in 'experienceStages', 'skillsStages', 'magicLevelStages') {
	$block = [regex]::Match($stages, "(?s)$table\s*=\s*\{(.*?)\n\}").Groups[1].Value
	$rows = [regex]::Matches($block, 'minlevel\s*=\s*(\d+)(?:,\s*maxlevel\s*=\s*(\d+))?,\s*multiplier\s*=\s*([\d.]+)')
	Check ($rows.Count -gt 0) "$table has stages"
	foreach ($row in $rows) {
		$range = if ($row.Groups[2].Success) { "$($row.Groups[1].Value)-$($row.Groups[2].Value)" } else { "$($row.Groups[1].Value)+" }
		$cell = "| $range | $(Rate $row.Groups[3].Value) |"
		Check ($info.Contains($cell)) "SERVER-INFO lists $table $cell"
	}
}

$expect = [ordered]@{
	'worldType no-pvp' = @{ ok = (Setting 'worldType') -eq 'no-pvp'; text = '**Optional PvP**' }
	'freePremium' = @{ ok = (Setting 'freePremium') -eq 'true'; text = '**Free for everyone**' }
	'rateLoot 1' = @{ ok = (Setting 'rateLoot') -eq '1'; text = '**x1** (the normal rate)' }
	'lowLevelBonusExp' = @{ ok = $true; text = "**+$(Setting 'lowLevelBonusExp')% up to level 50**" }
	'adventurersBlessingLevel' = @{ ok = $true; text = "**All free up to level $([int](Setting 'adventurersBlessingLevel') - 1)**" }
	# (D78: LunarisOT's loyalty points are data/libs/systems/loyalty.lua's, one per daysPerPoint days of age and of VIP
	# bought; the engine's own loyaltyPointsPerCreationDay only feeds the Cyclopedia badges. R1, 2026-10-16: the check
	# still asked for the engine's "1 loyalty points per day" line, which D78 took off the page)
	'loyalty daysPerPoint' = @{ ok = $loyaltyDays -gt 0; text = "**1 point for every $loyaltyDays days**. Every **$loyaltyDays days of VIP bought**" }
	'houseLoseAfterInactivity' = @{ ok = $true; text = "**$(Setting 'houseLoseAfterInactivity') days without logging in**" }
	'daysToCloseBid' = @{ ok = $true; text = "Auctions last **$(Setting 'daysToCloseBid') days**" }
	'staminaOrangeDelay' = @{ ok = (Setting 'staminaPz') -eq 'true'; text = "1 minute per $(Setting 'staminaOrangeDelay') minutes" }
	'staminaGreenDelay' = @{ ok = $true; text = "1 per $(Setting 'staminaGreenDelay') minutes above 39:00" }
	'globalServerSaveTime' = @{ ok = (Setting 'globalServerSaveShutdown') -eq 'true'; text = "**$((Setting 'globalServerSaveTime').Substring(0, 5)) US Eastern**, with a restart" }
	'autoLoot' = @{ ok = (Setting 'autoLoot') -eq 'true'; text = '`!autoloot on`' }
	'houseRentRate 0.25' = @{ ok = (Setting 'houseRentRate') -eq '0.25' -and (Setting 'houseRentPeriod') -eq 'never'; text = 'a quarter of the house''s monthly rent' }
}
foreach ($k in $expect.Keys) {
	$e = $expect[$k]
	Check ($e.ok -and $info.Contains($e.text)) "SERVER-INFO matches $k ($($e.text))"
}
if ($failed) { Write-Host "$failed check(s) failed"; exit 1 }
Write-Host 'SERVER-INFO.md matches the configuration'
