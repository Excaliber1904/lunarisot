# Static checks of the store catalog (server/data/modules/scripts/gamestore/catalog) that the in-game purchase test
# (p2_store) cannot see:
#   - every mount offer's id is the mount of that name in data/XML/mounts.xml (a wrong id sells another mount)
#   - every outfit offer's looktypes are a female/male pair in data/XML/outfits.xml with the offer's name
#   - every mount, outfit and item the store sells exists in the 15.11 client (client/assets/appearances-*.dat)
#   powershell -ExecutionPolicy Bypass -File deploy\tests\store-catalog-check.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$cat = "$R\server\data\modules\scripts\gamestore\catalog"
$problems = New-Object System.Collections.Generic.List[string]
$checked = @{ mounts = 0; outfits = 0; items = 0 }

# offers as (file, name, lines) blocks: a block starts at a "name =" line
function Get-Offers([string]$file) {
	$offers = @(); $current = $null
	foreach ($line in Get-Content "$cat\$file") {
		if ($line -match '^\s+name = "(.+?)",') {
			if ($current) { $offers += $current }
			$current = [pscustomobject]@{ file = $file; name = $matches[1]; text = '' }
		} elseif ($current) {
			$current.text += "$line`n"
		}
	}
	if ($current) { $offers += $current }
	$offers
}

$mountsXml = [xml](Get-Content "$R\server\data\XML\mounts.xml" -Raw)
$mounts = @{}
foreach ($m in $mountsXml.mounts.mount) { $mounts[[int]$m.id] = $m }
$outfitsXml = [xml](Get-Content "$R\server\data\XML\outfits.xml" -Raw)
$outfits = @{}
foreach ($o in $outfitsXml.outfits.outfit) { $outfits[[int]$o.looktype] = $o }

$client = @{ item = @{}; outfit = @{} }
$dat = Get-ChildItem "$R\client\assets" -Filter 'appearances-*.dat' -ErrorAction SilentlyContinue | Select-Object -First 1
if ($dat) {
	$exe = "$R\tools\appearanceids\appearanceids.exe"
	if (-not (Test-Path $exe)) {
		$env:GOCACHE = "$R\tools\gocache"; $env:GOPATH = "$R\tools\gopath"; $env:GOTOOLCHAIN = 'local'
		Push-Location "$R\tools\appearanceids"
		try { & "$R\tools\go\bin\go.exe" build -o appearanceids.exe . } finally { Pop-Location }
		if ($LASTEXITCODE -ne 0) { throw 'building tools\appearanceids failed' }
	}
	foreach ($line in & $exe $dat.FullName) {
		$kind, $id = $line.Split(' ')
		$client[$kind][[int]$id] = $true
	}
} else {
	Write-Host 'client\assets\appearances-*.dat not found: client checks skipped'
}

foreach ($file in (Get-ChildItem $cat -Filter *.lua).Name) {
	foreach ($offer in Get-Offers $file) {
		if ($offer.text -match 'OFFER_TYPE_MOUNT' -and $offer.text -match '(?m)^\s+id = (\d+),') {
			$checked.mounts++
			$id = [int]$matches[1]
			$m = $mounts[$id]
			if (-not $m) { $problems.Add("$file '$($offer.name)': mount id $id is not in mounts.xml") }
			elseif ($m.name -ne $offer.name) { $problems.Add("$file '$($offer.name)': mount id $id is '$($m.name)' in mounts.xml") }
			elseif ($dat -and -not $client.outfit[[int]$m.clientid]) { $problems.Add("$file '$($offer.name)': mount looktype $($m.clientid) is not in the client") }
		}
		if ($offer.text -match 'OFFER_TYPE_OUTFIT' -and $offer.text -match 'sexId = \{ female = (\d+), male = (\d+) \}') {
			$checked.outfits++
			$female, $male = [int]$matches[1], [int]$matches[2]
			$f, $m = $outfits[$female], $outfits[$male]
			$base = $offer.name -replace '^Full ', '' -replace ' Outfit$', '' -replace '\(wo\)', '' # "Retro Noble(wo)man"
			if (-not $f -or -not $m) { $problems.Add("$file '$($offer.name)': looktype $female/$male not in outfits.xml") }
			elseif ($f.type -ne '0' -or $m.type -ne '1') { $problems.Add("$file '$($offer.name)': $female must be female and $male male in outfits.xml") }
			elseif ($base -notlike "*$($m.name)*" -and $m.name -notlike "*$base*" -and $base -notlike "*$($f.name)*") { $problems.Add("$file '$($offer.name)': looktypes $female/$male are '$($f.name)'/'$($m.name)'") }
			foreach ($lt in $female, $male) {
				if ($dat -and -not $client.outfit[$lt]) { $problems.Add("$file '$($offer.name)': outfit looktype $lt is not in the client") }
			}
		}
		if ($offer.text -match '(?m)^\s+itemtype = (\{ )?(\d+)(, (\d+))?') {
			foreach ($id in @($matches[2], $matches[4]) | Where-Object { $_ }) {
				$checked.items++
				if ($dat -and -not $client.item[[int]$id]) { $problems.Add("$file '$($offer.name)': item $id is not in the client") }
			}
		}
	}
}

Write-Host ("Checked {0} mount offers, {1} outfit offers, {2} item ids" -f $checked.mounts, $checked.outfits, $checked.items)
$problems | ForEach-Object { Write-Host "FAIL $_" }
Write-Host ("{0} problems" -f $problems.Count)
if ($problems.Count -gt 0) { exit 1 }
