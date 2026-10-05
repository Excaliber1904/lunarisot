# Builds the review pack for an outside AI reviewer (owner, 2026-10-05; how to use it: deploy/review-pack/README.md):
# one small zip per area of LunarisOT, each with the brief (BRIEF.md), the area's prompt (prompts\NN-*.md), FILES.txt
# and only text files, taken from the last commit (git archive HEAD), plus a few generated helpers (wide-context
# diffs, NPC price and monster tables, tracker sections). Every zip stays under -MaxTokens (estimated at 3.3
# characters a token) so the reviewer, with a 1M-token context, can read all of it and still have room for its answer
# and two follow-up rounds. Secrets never go in: the files come from git (config.lua, key.pem and *.local.* are never
# committed), keys and certificates are left out by type, and every zip is scanned before it is written.
#   powershell -ExecutionPolicy Bypass -File deploy\review-pack\build-review-pack.ps1 [-Only 01,08] [-MaxTokens 400000]
#   powershell -ExecutionPolicy Bypass -File deploy\review-pack\build-review-pack.ps1 -Extra "path1;path2" -ExtraName 02-payments-extra1
#     (-Extra: the files the reviewer asked for in a follow-up round, as git paths; capped at -ExtraMaxTokens)
# Output: deploy\out\review-pack\LunarisOT-NN-<area>.zip, NN-<area>.files.txt beside it, and SUMMARY.txt. Temporary
# files go to %TEMP%\lunaris-review-pack; nothing in the repository changes.
param(
	[string]$Only = '',
	[int]$MaxTokens = 400000,
	[string]$Extra = '',
	[string]$ExtraName = '',
	[int]$ExtraMaxTokens = 150000
)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$git = "$R\tools\git\cmd\git.exe"
$tarExe = "$env:SystemRoot\System32\tar.exe"
$outDir = "$R\deploy\out\review-pack"
$work = Join-Path ([IO.Path]::GetTempPath()) 'lunaris-review-pack'
$charsPerToken = 3.3
$utf8 = New-Object Text.UTF8Encoding($false)
$commit = (& $git -C $R rev-parse --short HEAD).Trim()
$commitDate = (& $git -C $R log -1 --format=%cd --date=format:'%Y-%m-%d %H:%M' HEAD).Trim()
# pictures, fonts, binaries, archives, keys and certificates never go in a zip
$skipRx = '(?i)\.(png|gif|jpe?g|webp|bmp|svg|ico|ttf|otf|otfont|eot|woff2?|dat|spr|otbm|ogg|mp3|wav|mp4|zip|7z|tar|gz|exe|dll|pdb|apk|aab|keystore|jks|pdf|psd|pem|der|crt|p12|pfx|key|lunbak)$|(^|/)config\.lua$|\.local\.'
# things that look like real secrets; the one allowed line is a test's fake key (base64 "not a key")
$secretRx = @('sk_live_[0-9A-Za-z]{8,}', 'rk_live_[0-9A-Za-z]{8,}', 'sk_test_[0-9A-Za-z]{16,}', 'whsec_[0-9A-Za-z]{16,}',
	'-----BEGIN [A-Z ]*PRIVATE KEY-----', 'AKIA[0-9A-Z]{16}', 'xox[abp]-[0-9A-Za-z-]{10,}', 'ghp_[0-9A-Za-z]{30,}',
	'discord(app)?\.com/api/webhooks/\d{6,}/[\w-]{20,}', 'access_token\$production\$')
$secretAllowRx = 'bm90IGEga2V5'

if (Test-Path $work) { Remove-Item $work -Recurse -Force }
New-Item -ItemType Directory -Force $work, $outDir | Out-Null
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem

function Write-Utf8([string]$path, [string[]]$lines) {
	New-Item -ItemType Directory -Force (Split-Path $path) | Out-Null
	[IO.File]::WriteAllLines($path, $lines, $utf8)
}

# git paths from HEAD into a folder (tar keeps the paths)
function Expand-GitPaths([string]$dest, [string[]]$paths) {
	$tar = Join-Path $work 'part.tar'
	& $git -C $R archive --format=tar -o $tar HEAD -- @paths
	if ($LASTEXITCODE -ne 0) { throw "git archive failed for: $($paths -join ', ')" }
	New-Item -ItemType Directory -Force $dest | Out-Null
	& $tarExe -xf $tar -C $dest
	if ($LASTEXITCODE -ne 0) { throw 'tar -xf failed' }
	Remove-Item $tar -Force
}

# one HEAD copy of files the generators read
$headDone = @{}
function Get-Head([string]$rel) {
	$root = Join-Path $work 'head'
	if (-not $headDone.ContainsKey($rel)) { Expand-GitPaths $root @($rel); $headDone[$rel] = $true }
	return (Join-Path $root ($rel -replace '/', '\'))
}

function Add-Section([string]$stage, [string]$file, [string]$startRx, [string]$endRx, [string]$outRel) {
	$lines = [IO.File]::ReadAllLines((Get-Head $file), $utf8)
	$out = New-Object Collections.Generic.List[string]
	$out.Add("<!-- Excerpt of $file at commit $commit -->")
	$on = $false
	foreach ($l in $lines) {
		if (-not $on -and $l -match $startRx) { $on = $true }
		elseif ($on -and $l -match $endRx) { break }
		if ($on) { $out.Add($l) }
	}
	if (-not $on) { throw "section '$startRx' not found in $file" }
	Write-Utf8 (Join-Path $stage $outRel) $out.ToArray()
}

# the release's files that a diff series touches, before (a) and after (b) every diff in it
$patchedTrees = @{}
function Get-PatchedTree([string]$diffDirRel, [string]$srcRoot) {
	if ($patchedTrees.ContainsKey($diffDirRel)) { return $patchedTrees[$diffDirRel] }
	if (-not (Test-Path $srcRoot)) { throw "source for $diffDirRel is missing: $srcRoot" }
	$diffs = @(Get-ChildItem (Get-Head $diffDirRel) -Filter *.diff | Sort-Object Name)
	$touched = @($diffs | ForEach-Object { Select-String -LiteralPath $_.FullName -Pattern '^\+\+\+ b/(.+)$' |
			ForEach-Object { $_.Matches[0].Groups[1].Value.Trim() } } | Sort-Object -Unique)
	$tree = Join-Path $work ('tree-' + ($diffDirRel -replace '[\\/]', '-'))
	foreach ($side in 'a', 'b') {
		foreach ($f in $touched) {
			$src = Join-Path $srcRoot $f
			if (Test-Path -LiteralPath $src) {
				$dst = Join-Path "$tree\$side" $f
				New-Item -ItemType Directory -Force (Split-Path $dst) | Out-Null
				Copy-Item -LiteralPath $src $dst
			}
		}
	}
	$env:GIT_CEILING_DIRECTORIES = $work # the temp tree is no repository: never look for one above it
	Push-Location "$tree\b"
	try {
		foreach ($d in $diffs) {
			& $git -c core.autocrlf=false apply --whitespace=nowarn $d.FullName
			if ($LASTEXITCODE -ne 0) { throw "$($d.Name) does not apply to $srcRoot" }
		}
	} finally { Pop-Location }
	$patchedTrees[$diffDirRel] = @{ Tree = $tree; Touched = $touched }
	return $patchedTrees[$diffDirRel]
}

function Add-WideDiff([string]$stage, [string]$diffDirRel, [string]$srcRoot, [string]$outRel, [int]$ctx) {
	$t = Get-PatchedTree $diffDirRel $srcRoot
	$out = Join-Path $stage $outRel
	New-Item -ItemType Directory -Force (Split-Path $out) | Out-Null
	Push-Location $t.Tree
	try { & $git -c core.quotepath=false diff --no-index --no-prefix "-U$ctx" "--output=$out" a b } finally { Pop-Location }
	if ($LASTEXITCODE -gt 1) { throw "git diff --no-index failed for $diffDirRel" }
}

# whole files as built (after every diff); files no diff touches come from the release as they are
function Add-PatchedFiles([string]$stage, [string]$diffDirRel, [string]$srcRoot, [string]$outDirRel, [string[]]$files) {
	$t = Get-PatchedTree $diffDirRel $srcRoot
	foreach ($f in $files) {
		$src = Join-Path "$($t.Tree)\b" $f
		if (-not (Test-Path -LiteralPath $src)) { $src = Join-Path $srcRoot $f }
		$dst = Join-Path (Join-Path $stage $outDirRel) $f
		New-Item -ItemType Directory -Force (Split-Path $dst) | Out-Null
		Copy-Item -LiteralPath $src $dst
	}
}

# the Go login server as build-login-server.ps1 builds it: opentibiabr/login-server with our changed files on top
function Add-LoginServer([string]$stage) {
	$src = "$R\login-server-src"
	if (-not (Test-Path "$src\src\main.go")) { throw 'login-server-src\ is missing (the opentibiabr/login-server source)' }
	$dst = Join-Path $stage 'login-server'
	$files = @(Get-ChildItem "$src\src" -Recurse -File -Include *.go) + @(Get-Item "$src\go.mod")
	foreach ($f in $files) {
		$to = Join-Path $dst $f.FullName.Substring($src.Length + 1)
		New-Item -ItemType Directory -Force (Split-Path $to) | Out-Null
		Copy-Item -LiteralPath $f.FullName $to
	}
	$ov = Get-Head 'deploy/login-server-overrides'
	foreach ($f in Get-ChildItem $ov -Recurse -File | Where-Object { $_.Name -match '\.go$|^go\.mod$' }) {
		$to = Join-Path $dst $f.FullName.Substring($ov.Length + 1)
		New-Item -ItemType Directory -Force (Split-Path $to) | Out-Null
		Copy-Item -LiteralPath $f.FullName $to -Force
	}
}

function Csv([object[]]$values) {
	($values | ForEach-Object { $s = "$_"; if ($s -match '[",]') { '"' + $s.Replace('"', '""') + '"' } else { $s } }) -join ','
}

# every NPC shop line: the cheapest price a player pays and the best price an NPC pays, per item
function Add-NpcPrices([string]$stage) {
	$dir = Get-Head 'server/data-otservbr-global/npc'
	$items = @{}
	foreach ($f in Get-ChildItem $dir -Recurse -Filter *.lua) {
		$text = [IO.File]::ReadAllText($f.FullName, $utf8)
		foreach ($m in [regex]::Matches($text, 'itemName\s*=\s*"([^"]+)"([^}]*)\}')) {
			$rest = $m.Groups[2].Value
			if ($rest -notmatch 'clientId\s*=\s*(\d+)') { continue }
			$id = [int]$Matches[1]
			$sub = 0; if ($rest -match 'subType\s*=\s*(\d+)') { $sub = [int]$Matches[1] }
			$buy = 0; if ($rest -match '\bbuy\s*=\s*(\d+)') { $buy = [int64]$Matches[1] }
			$sell = 0; if ($rest -match '\bsell\s*=\s*(\d+)') { $sell = [int64]$Matches[1] }
			$key = "${id}:$sub"
			if (-not $items.ContainsKey($key)) {
				$items[$key] = @{ Id = $id; Sub = $sub; Name = $m.Groups[1].Value; Buy = 0; BuyNpc = ''; Sell = 0; SellNpc = ''; Npcs = @{} }
			}
			$e = $items[$key]
			$e.Npcs[$f.BaseName] = $true
			if ($buy -gt 0 -and ($e.Buy -eq 0 -or $buy -lt $e.Buy)) { $e.Buy = $buy; $e.BuyNpc = $f.BaseName }
			if ($sell -gt 0 -and $sell -gt $e.Sell) { $e.Sell = $sell; $e.SellNpc = $f.BaseName }
		}
	}
	$both = @($items.Values | Where-Object { $_.Buy -gt 0 -and $_.Sell -gt 0 } | Sort-Object { $_.Name })
	$head = Csv @('client_id', 'sub_type', 'item', 'cheapest_buy', 'cheapest_buy_npc', 'best_sell', 'best_sell_npc', 'npcs')
	$rows = foreach ($e in $both) { Csv @($e.Id, $e.Sub, $e.Name, $e.Buy, $e.BuyNpc, $e.Sell, $e.SellNpc, $e.Npcs.Count) }
	Write-Utf8 (Join-Path $stage 'generated\npc-prices.csv') (@($head) + @($rows))
	$gap = @($both | Where-Object { $_.Sell -gt $_.Buy } | Sort-Object { $_.Sell - $_.Buy } -Descending)
	$rows = foreach ($e in $gap) { Csv @($e.Id, $e.Sub, $e.Name, $e.Buy, $e.BuyNpc, $e.Sell, $e.SellNpc, $e.Npcs.Count) }
	Write-Utf8 (Join-Path $stage 'generated\npc-arbitrage.csv') (@($head) + @($rows))
	Write-Utf8 (Join-Path $stage 'generated\README.md') @(
		"# Generated tables (commit $commit)", '',
		'Made by `deploy/review-pack/build-review-pack.ps1` from every NPC script in `server/data-otservbr-global/npc/`.', '',
		'- `npc-prices.csv`: every item (client id + sub type) that at least one NPC sells and at least one NPC buys.',
		'  `cheapest_buy` = the lowest price a player pays an NPC for it; `best_sell` = the highest price an NPC pays a',
		'  player for it; the NPC columns are NPC script names; `npcs` = how many NPC scripts list the item.',
		"- `npc-arbitrage.csv`: the rows where ``best_sell`` is above ``cheapest_buy`` ($($gap.Count) items): buying from one NPC",
		'  and selling to another would make gold. Some shops only open after a quest, and some NPCs are not on the map,',
		'  so each row needs checking before it counts as an exploit.', '',
		"Items listed in shops: $($items.Count); sold and bought: $($both.Count).")
}

# every monster's experience and health, and how many the map spawns (world/otservbr-monster.xml)
function Add-Monsters([string]$stage) {
	$dir = Get-Head 'server/data-otservbr-global/monster'
	$xml = [IO.File]::ReadAllText((Get-Head 'server/data-otservbr-global/world/otservbr-monster.xml'), $utf8)
	$spawn = @{}
	foreach ($m in [regex]::Matches($xml, '<monster\s+name="([^"]+)"')) {
		$n = $m.Groups[1].Value.ToLowerInvariant()
		if ($spawn.ContainsKey($n)) { $spawn[$n]++ } else { $spawn[$n] = 1 }
	}
	$list = New-Object Collections.Generic.List[object]
	foreach ($f in Get-ChildItem $dir -Recurse -Filter *.lua) {
		$t = [IO.File]::ReadAllText($f.FullName, $utf8)
		$n = [regex]::Match($t, 'createMonsterType\("([^"]+)"')
		$x = [regex]::Match($t, 'monster\.experience\s*=\s*(\d+)')
		if (-not $n.Success -or -not $x.Success -or [int64]$x.Groups[1].Value -le 0) { continue }
		$hp = [regex]::Match($t, 'monster\.maxHealth\s*=\s*(\d+)')
		$cls = [regex]::Match($t, 'monster\.Bestiary\s*=\s*\{[^}]*?class\s*=\s*"([^"]+)"')
		$health = 0; if ($hp.Success) { $health = [int64]$hp.Groups[1].Value }
		$exp = [int64]$x.Groups[1].Value
		$ratio = ''; if ($health -gt 0) { $ratio = [math]::Round($exp / $health, 2) }
		$name = $n.Groups[1].Value
		$count = 0; if ($spawn.ContainsKey($name.ToLowerInvariant())) { $count = $spawn[$name.ToLowerInvariant()] }
		$folder = ($f.FullName.Substring($dir.Length + 1) -split '\\')[0]
		$bclass = ''; if ($cls.Success) { $bclass = $cls.Groups[1].Value }
		$list.Add([pscustomobject]@{ Name = $name; Exp = $exp; Hp = $health; Ratio = $ratio; Class = $bclass; Folder = $folder; Spawned = $count })
	}
	$rows = foreach ($e in ($list | Sort-Object Exp, Name)) { Csv @($e.Name, $e.Exp, $e.Hp, $e.Ratio, $e.Class, $e.Folder, $e.Spawned) }
	Write-Utf8 (Join-Path $stage 'generated\monsters.csv') (@(Csv @('name', 'experience', 'max_health', 'exp_per_hp', 'bestiary_class', 'folder', 'spawned_on_map')) + @($rows))
}

# our experience stages next to RubinOT's (D3: the same to level 400, ours x0.8 above), with the experience each band needs
function Add-StagesSummary([string]$stage) {
	$lua = [IO.File]::ReadAllText((Get-Head 'deploy/server-overrides/data/stages.lua'), $utf8)
	$block = [regex]::Match($lua, '(?s)experienceStages\s*=\s*\{(.*?)\n\}').Groups[1].Value
	$expAt = { param([double]$L) (50 * [math]::Pow($L - 1, 3) - 150 * [math]::Pow($L - 1, 2) + 400 * ($L - 1)) / 3 }
	$out = New-Object Collections.Generic.List[string]
	$out.Add("# Experience stages: LunarisOT next to RubinOT (commit $commit)")
	$out.Add('')
	$out.Add('Made by `deploy/review-pack/build-review-pack.ps1` from `deploy/server-overrides/data/stages.lua`. RubinOT''s')
	$out.Add('column follows our decision D3 (our stages are RubinOT''s up to level 400, then RubinOT''s multiplier x 0.8):')
	$out.Add('check it against RubinOT''s own site. Experience per level uses the real Tibia formula')
	$out.Add('(50/3) x ((L-1)^3 - 3(L-1)^2 + 8(L-1)). Levels 1-50 also get `lowLevelBonusExp` (config-settings.lua), and')
	$out.Add('stamina, VIP, loyalty, prey, boosts and events come on top (see `data/events/scripts/player.lua`).')
	$out.Add('')
	$out.Add('| Levels | LunarisOT | RubinOT | Experience to cross the band | The same in base (x1) experience |')
	$out.Add('|---|---:|---:|---:|---:|')
	foreach ($m in [regex]::Matches($block, 'minlevel\s*=\s*(\d+)\s*,\s*(?:maxlevel\s*=\s*(\d+)\s*,\s*)?multiplier\s*=\s*([\d.]+)')) {
		$min = [int]$m.Groups[1].Value
		$max = 1600; $label = "$min-1600 (open)"
		if ($m.Groups[2].Success) { $max = [int]$m.Groups[2].Value; $label = "$min-$max" }
		$mult = [double]::Parse($m.Groups[3].Value, [Globalization.CultureInfo]::InvariantCulture)
		$rubin = $mult; if ($min -gt 400) { $rubin = [math]::Round($mult / 0.8, 2) }
		$need = (& $expAt ($max + 1)) - (& $expAt $min)
		$out.Add(('| {0} | x{1} | x{2} | {3:N0} | {4:N0} |' -f $label, $mult, $rubin, $need, ($need / $mult)))
	}
	$out.Add('')
	$out.Add('Skill and magic-level stages: RubinOT''s (D3), as in `stages.lua`.')
	Write-Utf8 (Join-Path $stage 'generated\stages-summary.md') $out.ToArray()
}

$systems = 'deploy/server-overrides/data/libs/systems'
$areas = @(
	@{ Id = '01'; Name = 'vps-ops'
		Paths = @('deploy/linux', 'deploy/DEPLOY.md', 'deploy/build-bundle.ps1', 'deploy/apply-config.ps1', 'deploy/config-settings.lua',
			'deploy/build-login-server.ps1', 'deploy/new-game-key.ps1', 'deploy/payments.example.php', 'deploy/discord.example.php',
			'server/config.lua.dist', 'website/nginx-sample.conf', 'website/.htaccess.dist', 'scripts', 'deploy/tests/*.sh',
			'deploy/tests/backup-restore-check.ps1', 'deploy/tests/restore-drill.ps1', 'deploy/tests/install-website-check.ps1',
			'deploy/OVERNIGHT-REPORT-2026-10-04.md', 'deploy/HOSTING-RESEARCH.md', 'deploy/LAUNCH-DAY.md', 'deploy/LAUNCH-TIMELINE.md',
			'deploy/MULTIWORLD.md')
		Exclude = @()
		Extras = { param($s) Add-Section $s 'deploy/LAUNCH-PLAN.md' '^## Phase 6' '^## Quests and custom content' 'tracker\LAUNCH-PLAN-phases-6-8.md' } },
	@{ Id = '02'; Name = 'payments'
		Paths = @('website/plugins/lunaris-payments', 'website/plugins/lunaris-payments.json', 'deploy/payments.example.php',
			'deploy/PAYPAL-WEBHOOKS.md', 'deploy/VIP-LOYALTY-PLAN.md', 'deploy/STORE-AUDIT.md', 'deploy/CRYPTO-PROVIDERS.md',
			'scripts/payments-config.ps1', 'setup/myaac-bootstrap.php', 'website/system/src/CsrfToken.php', 'website/system/src/RateLimit.php',
			'deploy/server-overrides/data/libs/gamestore', 'deploy/server-overrides/data/modules/scripts/gamestore',
			"$systems/vip.lua", "$systems/founder.lua", "$systems/loyalty.lua",
			'deploy/server-overrides/data/scripts/globalevents/tibiaot_store_balance.lua',
			'deploy/server-overrides/data/scripts/globalevents/tibiaot_store_inbox_weight.lua',
			'deploy/server-overrides/data/scripts/globalevents/tibiaot_vip_sync.lua',
			'deploy/server-overrides/data/scripts/eventcallbacks/creature/tibiaot_vip_familiar.lua',
			'deploy/tests/p2_payments*', 'deploy/tests/p5_payments*', 'deploy/tests/payments-mock', 'deploy/tests/p2_store*',
			'deploy/tests/p2_vip*', 'deploy/tests/p2_founder.lua', 'deploy/tests/p2_loyalty_v2*', 'deploy/tests/store-catalog-check.ps1')
		Exclude = @()
		Extras = $null },
	@{ Id = '03'; Name = 'website-accounts'
		Paths = @('website/system', 'website/index.php', 'website/common.php', 'website/.htaccess.dist', 'website/composer.json', 'website/admin',
			'website/plugins/lunaris-security', 'website/plugins/lunaris-security.json', 'website/plugins/account-create-hint',
			'website/plugins/account-create-hint.json', 'website/plugins/email-confirmed-reward', 'website/plugins/email-confirmed-reward.json',
			'website/templates/tibiacom/account.*', 'website/templates/tibiacom/index.php', 'setup/php-router.php', 'setup/myaac-bootstrap.php',
			'deploy/tests/p5_security.php', 'deploy/tests/login-session-check.php')
		Exclude = @('website/system/libs/pot/*', 'website/system/locale/*', 'website/system/migrations/*', 'website/system/countries.conf.php',
			'website/plugins/lunaris-security/altcha/*.js', 'website/plugins/lunaris-security/altcha/*.css',
			# read-only game data pages and the command line: not accounts or security (keeps the zip under the cap)
			'website/system/pages/monsters.php', 'website/system/pages/spells.php', 'website/system/pages/exp-*',
			'website/system/templates/monster*', 'website/system/templates/spells*', 'website/system/templates/experience_*',
			'website/system/src/Monsters.php', 'website/system/src/Spells.php', 'website/system/src/Weapons.php',
			'website/system/src/Items.php', 'website/system/src/Commands/*', 'website/system/pages/houses.php',
			'website/system/templates/houses*', 'website/system/pages/last-kills.php', 'website/system/templates/lastkills*',
			'website/system/pages/records.php', 'website/system/pages/gallery.php', 'website/system/templates/gallery*')
		Extras = { param($s) Add-Section $s 'deploy/PATCHES.md' '^## MyAAC \(website\)' '^## Lunaris Client' 'tracker\PATCHES-website.md' } },
	@{ Id = '04'; Name = 'login'
		Paths = @('deploy/build-login-server.ps1', 'deploy/canary/fixes/f0*.diff', 'deploy/ltc/fixes/login-tokens.diff',
			'deploy/ltc/client/modules/client_launch/rsa.lua', 'deploy/ltc/client/modules/client_launch/keys.lua',
			'deploy/ltc/cxx/c2-https-trust.diff', 'deploy/ltc/cxx/c4-dpapi.diff', 'setup/tibia-protocol.php', 'setup/test-game-login.php',
			'deploy/new-game-key.ps1', 'deploy/patch-standard-client.ps1', 'deploy/tests/login-premium-check.ps1',
			'deploy/tests/login-session-check.php', 'deploy/tests/p5_game_logins.php', 'deploy/tests/p3_login_screen.php',
			'deploy/tests/gamekey-startup-check.ps1', 'deploy/CLIENT-LAUNCH-RESEARCH.md')
		Exclude = @()
		Extras = { param($s)
			Add-LoginServer $s
			Add-Section $s 'deploy/PATCHES.md' '^## Login server' '^## MyAAC \(website\)' 'tracker\PATCHES-login-server.md'
			Add-PatchedFiles $s 'deploy/canary/fixes' "$R\server" 'engine-patched' @('src/security/rsa.cpp', 'src/account/account.cpp',
				'src/io/iologindata.cpp', 'src/canary_server.cpp') } },
	@{ Id = '05'; Name = 'client'
		Paths = @('deploy/ltc/client/lunaris_boot.lua', 'deploy/ltc/client/modules/client_launch', 'deploy/ltc/client/modules/client_reports',
			'deploy/ltc/client/modules/game_lunaris_report', 'deploy/ltc/client/modules/client_lunaris_screen',
			'deploy/ltc/client/modules/game_lunaris_helpers', 'deploy/ltc/cxx', 'deploy/ltc/fixes', 'deploy/ltc/upstream',
			'deploy/ltc/release-update.ps1', 'deploy/ltc/new-update-key.ps1', 'deploy/ltc/backup-update-keys.ps1', 'deploy/ltc/UPDATE-KEYS.md',
			'deploy/ltc/build-ltc.ps1', 'deploy/ltc/build-otc.ps1', 'deploy/ltc/reports.ps1', 'deploy/ltc/installer', 'deploy/ltc/LICENSES.txt',
			'website/plugins/lunaris-client', 'website/plugins/lunaris-client.json', 'setup/releases.json',
			'deploy/login-server-overrides/src/api/client_report*', 'deploy/PLAYER-REPORTS.md', 'deploy/CLIENT-PLAN.md')
		Exclude = @('deploy/ltc/fixes/options-lunaris.diff', 'deploy/ltc/fixes/login-screen-look.diff', 'deploy/ltc/fixes/forge-window.diff')
		Extras = { param($s)
			Add-WideDiff $s 'deploy/ltc/cxx' "$R\otclient\4.1\source" 'wide-context\client-cxx.diff' 25
			Add-Section $s 'deploy/PATCHES.md' '^## Lunaris Client' '^## Maintenance tools' 'tracker\PATCHES-client.md' } },
	@{ Id = '06'; Name = 'engine'
		Paths = @('deploy/canary', 'deploy/FORGE-ENGINE-AUDIT.md', 'deploy/WHEEL-ENGINE-PLAN.md')
		Exclude = @()
		Extras = { param($s)
			Add-WideDiff $s 'deploy/canary/fixes' "$R\server" 'wide-context\engine-all-fixes.diff' 20
			Add-Section $s 'deploy/PATCHES.md' '^### Our own engine build' '^## Launch changes' 'tracker\PATCHES-engine.md' } },
	@{ Id = '07'; Name = 'economy'
		Paths = @($systems, 'deploy/server-overrides/data/libs/functions', 'deploy/server-overrides/data/npclib',
			'deploy/server-overrides/data/scripts', 'deploy/server-overrides/data/modules/scripts/daily_reward',
			'deploy/server-overrides/data-otservbr-global/scripts', 'deploy/config-settings.lua', 'tools/storage-check.php',
			'deploy/SERVER-INFO.md', 'deploy/TASK-SYSTEM.md', 'deploy/LOOT-AUDIT.md', 'deploy/GM-HANDBOOK.md')
		Exclude = @('deploy/server-overrides/data-otservbr-global/scripts/quests/*')
		Extras = { param($s) Add-NpcPrices $s } },
	@{ Id = '08'; Name = 'rates-competitiveness'
		Paths = @('deploy/server-overrides/data/stages.lua', 'deploy/config-settings.lua', 'server/config.lua.dist',
			'deploy/server-overrides/data/events/scripts/player.lua', 'deploy/server-overrides/data/events/scripts/party.lua',
			"$systems/vip.lua", "$systems/loyalty.lua", "$systems/daily_boosts.lua", "$systems/event_calendar.lua",
			"$systems/moon_hunts.lua", "$systems/blessing.lua", "$systems/founder.lua",
			'deploy/server-overrides/data/scripts/actions/items/exercise_training_weapons.lua',
			'deploy/server-overrides/data/scripts/globalevents/tibiaot_daily_boosts.lua',
			'deploy/server-overrides/data/modules/scripts/gamestore/catalog/consumables_exercise_weapons.lua',
			'deploy/server-overrides/data/modules/scripts/gamestore/catalog/extras_usefull_things.lua',
			'deploy/server-overrides/data/modules/scripts/daily_reward/daily_reward.lua',
			'deploy/SERVER-INFO.md', 'deploy/content-research/E-competitors.md', 'deploy/content-research/F-balance.md',
			'deploy/VIP-LOYALTY-PLAN.md', 'deploy/EVENT-CALENDAR.md', 'deploy/TASK-SYSTEM.md')
		Exclude = @()
		Extras = { param($s)
			Add-Monsters $s
			Add-StagesSummary $s
			Add-Section $s 'deploy/LAUNCH-PLAN.md' '^## Decisions' '^## Phase 0' 'tracker\LAUNCH-PLAN-decisions.md' } },
	@{ Id = '09'; Name = 'quests'
		Paths = @('deploy/server-overrides/data-otservbr-global/scripts/quests', 'deploy/server-overrides/data-otservbr-global/lib/quests',
			'deploy/server-overrides/data-otservbr-global/lib/core', 'deploy/quests', 'deploy/QUESTS-PLAYTEST.md', 'tools/storage-check.php')
		Exclude = @()
		Extras = $null },
	@{ Id = '10'; Name = 'website-features'
		Paths = @('website/plugins/lunaris-site', 'website/plugins/lunaris-site.json', 'website/plugins/lunaris-rankings',
			'website/plugins/lunaris-rankings.json', 'website/plugins/lunaris-events', 'website/plugins/lunaris-events.json',
			'website/plugins/lunaris-gm', 'website/plugins/lunaris-gm.json', 'website/plugins/lunaris-discord',
			'website/plugins/lunaris-discord.json', 'website/plugins/lunaris-client', 'website/plugins/lunaris-client.json',
			'website/templates/tibiacom', 'setup/changelog-entries.php', 'setup/faq-entries.php', 'setup/trust-pages.php',
			'deploy/WEBSITE-PLAN.md', 'deploy/DISCORD.md', 'deploy/OWNER-INPUTS.md', 'deploy/discord.example.php',
			'scripts/page-check.ps1', 'scripts/web-crawl-test.ps1')
		Exclude = @('website/templates/tibiacom/*-OFL.txt')
		Extras = $null },
	@{ Id = '11'; Name = 'features-growth'
		Paths = @('deploy/SERVER-INFO.md', 'deploy/QUESTS-AND-CONTENT-PLAN.md', 'deploy/quests/QUEST-REGISTER.md', 'deploy/VIP-LOYALTY-PLAN.md',
			'deploy/EVENT-CALENDAR.md', 'deploy/TASK-SYSTEM.md', 'deploy/WEBSITE-PLAN.md', 'deploy/CLIENT-PLAN.md', 'deploy/MULTIWORLD.md',
			'deploy/LAUNCH-TIMELINE.md', 'deploy/LAUNCH-DAY.md', 'deploy/marketing', 'deploy/content-research/E-competitors.md',
			'deploy/content-research/F-balance.md', 'deploy/content-research/D-quest-design.md')
		Exclude = @('deploy/marketing/*.php', 'deploy/marketing/banners/*', 'deploy/marketing/research/LAUNCH-SQL-CHECK.txt')
		Extras = { param($s)
			Add-Section $s 'deploy/LAUNCH-PLAN.md' '^## Decisions' '^## Phase 0' 'tracker\LAUNCH-PLAN-decisions.md'
			$a = Join-Path $work 'phases-a'; $b = Join-Path $work 'phases-b'
			Add-Section $a 'deploy/LAUNCH-PLAN.md' '^## Phase 3' '^## Phase 4' 'x.md'
			Add-Section $b 'deploy/LAUNCH-PLAN.md' '^## Phase 6' '^## Session log' 'x.md'
			Write-Utf8 (Join-Path $s 'tracker\LAUNCH-PLAN-phases.md') (@([IO.File]::ReadAllLines("$a\x.md", $utf8)) + @('') + @([IO.File]::ReadAllLines("$b\x.md", $utf8) | Select-Object -Skip 1)) } }
)

function Build-Zip([string]$label, [string[]]$paths, [string[]]$exclude, $extras, [string]$promptFile, [int]$cap) {
	$stage = Join-Path $work "stage-$label"
	Expand-GitPaths $stage $paths
	# leave out pictures, binaries, keys and the area's own exclusions
	foreach ($f in @(Get-ChildItem $stage -Recurse -File)) {
		$rel = $f.FullName.Substring($stage.Length + 1).Replace('\', '/')
		$drop = $rel -match $skipRx
		foreach ($x in $exclude) { if ($rel -like $x) { $drop = $true } }
		if ($drop) { Remove-Item -LiteralPath $f.FullName -Force }
	}
	if ($extras) { & $extras $stage }
	Get-ChildItem $stage -Recurse -Directory | Sort-Object { $_.FullName.Length } -Descending |
		Where-Object { -not (Get-ChildItem -LiteralPath $_.FullName -Force) } | Remove-Item -Force
	Copy-Item "$PSScriptRoot\BRIEF.md" "$stage\00-BRIEF.md"
	Copy-Item $promptFile "$stage\00-PROMPT.md"

	$files = @(Get-ChildItem $stage -Recurse -File | Sort-Object FullName)
	$bytes = ($files | Measure-Object Length -Sum).Sum
	$tokens = [int]($bytes / $charsPerToken)
	$list = New-Object Collections.Generic.List[string]
	$list.Add("LunarisOT review pack: $label")
	$list.Add("Made from commit $commit ($commitDate) by deploy/review-pack/build-review-pack.ps1")
	$list.Add(('{0} files, {1:N0} KB, about {2:N0} tokens' -f $files.Count, ($bytes / 1KB), $tokens))
	$list.Add('')
	foreach ($f in $files) { $list.Add(('{0,8:N1} KB  {1}' -f ($f.Length / 1KB), $f.FullName.Substring($stage.Length + 1).Replace('\', '/'))) }
	Write-Utf8 "$stage\FILES.txt" $list.ToArray()
	$tokens = [int](($bytes + (Get-Item "$stage\FILES.txt").Length) / $charsPerToken)
	if ($tokens -gt $cap) {
		$big = $files | Sort-Object Length -Descending | Select-Object -First 12 | ForEach-Object { '  {0,8:N0} KB  {1}' -f ($_.Length / 1KB), $_.FullName.Substring($stage.Length + 1) }
		throw ("{0} is about {1:N0} tokens, over the cap of {2:N0}. Biggest files:`n{3}" -f $label, $tokens, $cap, ($big -join "`n"))
	}

	# secrets: stop on anything that looks like a real key, password token or webhook address
	$hits = @(Get-ChildItem $stage -Recurse -File | Select-String -Pattern $secretRx -AllMatches | Where-Object { $_.Line -notmatch $secretAllowRx })
	if ($hits.Count) {
		$where = $hits | Select-Object -First 10 | ForEach-Object { '  {0}:{1}' -f $_.Path.Substring($stage.Length + 1), $_.LineNumber }
		throw ("{0}: {1} line(s) look like secrets, nothing written:`n{2}" -f $label, $hits.Count, ($where -join "`n"))
	}

	$zip = Join-Path $outDir "LunarisOT-$label.zip"
	if (Test-Path $zip) { Remove-Item $zip -Force }
	$fs = [IO.File]::Open($zip, [IO.FileMode]::CreateNew)
	try {
		$za = New-Object IO.Compression.ZipArchive($fs, [IO.Compression.ZipArchiveMode]::Create)
		try {
			foreach ($f in Get-ChildItem $stage -Recurse -File) {
				$name = $f.FullName.Substring($stage.Length + 1).Replace('\', '/') # forward slashes: every unzip tool reads them
				[void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($za, $f.FullName, $name, [IO.Compression.CompressionLevel]::Optimal)
			}
		} finally { $za.Dispose() }
	} finally { $fs.Dispose() }
	Copy-Item "$stage\FILES.txt" (Join-Path $outDir "$label.files.txt") -Force
	return [pscustomobject]@{ Zip = "LunarisOT-$label.zip"; Files = $files.Count + 1; Tokens = $tokens; MB = [math]::Round((Get-Item $zip).Length / 1MB, 2) }
}

$results = @()
try {
	if ($Extra) {
		if (-not $ExtraName) { throw '-Extra needs -ExtraName (for example 02-payments-extra1)' }
		$prompt = Join-Path $work 'extra-prompt.md'
		Write-Utf8 $prompt @("# Extra files: $ExtraName", '',
			'These are the files you asked for in the last round. Read them, then continue the review in the same format',
			'(00-BRIEF.md has it), with only new findings or corrections, numbering on from where you stopped.')
		$results += Build-Zip $ExtraName ($Extra -split ';' | ForEach-Object { $_.Trim() } | Where-Object { $_ }) @() $null $prompt $ExtraMaxTokens
	} else {
		$want = @($Only -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
		foreach ($a in $areas) {
			if ($want.Count -and $want -notcontains $a.Id) { continue }
			$label = "$($a.Id)-$($a.Name)"
			$prompt = "$PSScriptRoot\prompts\$label.md"
			if (-not (Test-Path $prompt)) { throw "the prompt for $label is missing: $prompt" }
			Write-Host "building $label ..."
			$results += Build-Zip $label $a.Paths $a.Exclude $a.Extras $prompt $MaxTokens
		}
	}
} finally {
	Remove-Item Env:\GIT_CEILING_DIRECTORIES -ErrorAction SilentlyContinue
}

$summary = @("Review pack from commit $commit ($commitDate); token cap $MaxTokens per zip", '') +
	@($results | ForEach-Object { '{0,-44} {1,5} files  ~{2,8:N0} tokens  {3,6:N2} MB' -f $_.Zip, $_.Files, $_.Tokens, $_.MB })
if (-not $Extra) { Write-Utf8 (Join-Path $outDir 'SUMMARY.txt') $summary }
$summary | ForEach-Object { Write-Host $_ }
Write-Host "Zips in $outDir"
