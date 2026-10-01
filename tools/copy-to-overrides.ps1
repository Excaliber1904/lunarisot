# Copies changed datapack files from server/ to deploy/server-overrides/ (the second copy every datapack change needs,
# PATCHES.md). Refuses to overwrite an override that differs both from the committed server/ file and from the new
# one, so a change made only in the override copy (or by another chat) is never lost silently.
#   powershell -ExecutionPolicy Bypass -File tools\copy-to-overrides.ps1 data-otservbr-global\npc\towncryer.lua [...]
param([Parameter(Mandatory, ValueFromRemainingArguments)][string[]]$Paths)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent $PSScriptRoot
$git = "$R\tools\git\cmd\git.exe"
$failed = 0
foreach ($p in $Paths) {
	$rel = ($p -replace '\\', '/') -replace '^/?(server/)?', ''
	$src = "$R\server\$rel"
	$dst = "$R\deploy\server-overrides\$rel"
	if (-not (Test-Path $src)) { Write-Host "MISSING  server/$rel"; $failed++; continue }
	if (Test-Path $dst) {
		$dstBlob = & $git -C $R hash-object --path="server/$rel" $dst
		$srcBlob = & $git -C $R hash-object --path="server/$rel" $src
		$headBlob = & $git -C $R rev-parse --verify --quiet "HEAD:server/$rel"
		if ($dstBlob -ne $srcBlob -and $dstBlob -ne $headBlob) {
			Write-Host "REFUSED  $rel (the override differs from the committed server copy: merge by hand)"
			$failed++
			continue
		}
	}
	New-Item -ItemType Directory -Force (Split-Path $dst) | Out-Null
	Copy-Item $src $dst -Force
	Write-Host "copied   $rel"
}
exit $failed
