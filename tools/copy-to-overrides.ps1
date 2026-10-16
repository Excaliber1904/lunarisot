# Copies changed datapack files from server/ to deploy/server-overrides/ (the second copy every datapack change needs,
# PATCHES.md). Refuses to overwrite an override that differs both from the committed server/ file and from the new
# one, so a change made only in the override copy (or by another chat) is never lost silently.
#   powershell -ExecutionPolicy Bypass -File tools\copy-to-overrides.ps1 data-otservbr-global\npc\towncryer.lua [...]
# -Root <folder>: another repository to work in (its test, deploy/tests/tools_copy_to_overrides.php); git stays ours.
param([string]$Root = '', [Parameter(Mandatory, ValueFromRemainingArguments)][string[]]$Paths)
$ErrorActionPreference = 'Stop'
$R = if ($Root) { $Root } else { Split-Path -Parent $PSScriptRoot }
$git = "$(Split-Path -Parent $PSScriptRoot)\tools\git\cmd\git.exe"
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
		# (a file with no committed version: an earlier copy of the same new file; "git show" of it would write to stderr,
		# which this script's 'Stop' turns into a stop: finding (142) of P0-F)
		if ($headBlob -and $dstBlob -ne $srcBlob -and $dstBlob -ne $headBlob) {
			# an earlier, uncommitted copy of the same work is fine: every line the override added (against the committed
			# server file) is still in the new server file
			$committed = @(& $git -C $R show "HEAD:server/$rel" 2>$null)
			$new = [IO.File]::ReadAllLines($src)
			$added = @([IO.File]::ReadAllLines($dst) | Where-Object { $committed -notcontains $_ })
			$lost = @($added | Where-Object { $new -notcontains $_ })
			if ($lost.Count -gt 0) {
				Write-Host "REFUSED  $rel (the override has $($lost.Count) line(s) the server copy lacks, e.g. '$($lost[0].Trim())': merge by hand)"
				$failed++
				continue
			}
		}
	}
	New-Item -ItemType Directory -Force (Split-Path $dst) | Out-Null
	Copy-Item $src $dst -Force
	Write-Host "copied   $rel"
}
exit $failed
