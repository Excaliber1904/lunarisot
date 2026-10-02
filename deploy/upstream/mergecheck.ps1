$s = "$(if ($env:LUNARIS_UPSTREAM_WORK) { $env:LUNARIS_UPSTREAM_WORK } else { Join-Path $env:TEMP 'lunaris-upstream' })"
$git = "$PSScriptRoot\..\..\tools\git\cmd\git.exe"
$srv = "$PSScriptRoot\..\..\server"
$w = "$s\research-upstream\_merge"
New-Item -ItemType Directory -Force $w | Out-Null
Set-Location "$s\canary"
$enc = New-Object System.Text.UTF8Encoding($false)
$rows = Get-Content "$s\research-upstream\canary-filestate.txt" -Encoding UTF8 | Where-Object { $_ -match '^other\t' }
$out = New-Object System.Collections.ArrayList
foreach ($r in $rows) {
  $p = ($r -split "`t")[1]
  $local = Join-Path $srv ($p -replace '/', '\')
  $ours = [System.IO.File]::ReadAllText($local).Replace("`r`n", "`n")
  [System.IO.File]::WriteAllText("$w\ours", $ours, $enc)
  cmd /c "`"$git`" show `"v3.6.1:$p`" > `"$w\base`" 2>nul"
  cmd /c "`"$git`" show `"origin/main:$p`" > `"$w\theirs`""
  foreach ($f in 'base','theirs') { $x = [System.IO.File]::ReadAllText("$w\$f").Replace("`r`n", "`n"); if (-not $x.EndsWith("`n")) { $x += "`n" }; [System.IO.File]::WriteAllText("$w\$f", $x, $enc) }
  # normalize trailing newline of ours
  if (-not $ours.EndsWith("`n")) { [System.IO.File]::WriteAllText("$w\ours", $ours + "`n", $enc) }
  Copy-Item "$w\ours" "$w\merged" -Force
  & $git merge-file "$w\merged" "$w\base" "$w\theirs" 2>$null
  $conf = $LASTEXITCODE
  $mergedTxt = [System.IO.File]::ReadAllText("$w\merged").TrimEnd("`n")
  $oursTxt = ([System.IO.File]::ReadAllText("$w\ours")).TrimEnd("`n")
  $state = ''
  if ($conf -gt 0) { $state = "CONFLICTS($conf)" }
  elseif ($conf -lt 0) { $state = 'merge-error' }
  elseif ($mergedTxt.TrimEnd("`n") -eq $oursTxt) { $state = 'upstream-included' }
  else { $state = 'upstream-MISSING(clean)' }
  [void]$out.Add("$state`t$p")
}
$out | Out-File -Encoding utf8 "$s\research-upstream\canary-mergecheck.txt"
$out | ForEach-Object { ($_ -split "`t")[0] } | Group-Object | Select-Object Count, Name | Format-Table -AutoSize | Out-String
