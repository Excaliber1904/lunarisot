$s = "$(if ($env:LUNARIS_UPSTREAM_WORK) { $env:LUNARIS_UPSTREAM_WORK } else { Join-Path $env:TEMP 'lunaris-upstream' })"
$git = "$PSScriptRoot\..\..\tools\git\cmd\git.exe"
$srv = "$PSScriptRoot\..\..\server"
$w = "$s\research-upstream\_merge"
Set-Location "$s\canary"
$enc = New-Object System.Text.UTF8Encoding($false)
$rows = Get-Content "$s\research-upstream\canary-mergecheck.txt" -Encoding UTF8 | Where-Object { $_ -notmatch '^upstream-included' }
$report = New-Object System.Collections.ArrayList
foreach ($r in $rows) {
  $p = ($r -split "`t")[1]
  $local = Join-Path $srv ($p -replace '/', '\')
  $ours = [System.IO.File]::ReadAllText($local).Replace("`r`n", "`n"); if (-not $ours.EndsWith("`n")) { $ours += "`n" }
  [System.IO.File]::WriteAllText("$w\ours", $ours, $enc)
  cmd /c "`"$git`" show `"v3.6.1:$p`" > `"$w\base`" 2>nul"
  cmd /c "`"$git`" show `"origin/main:$p`" > `"$w\theirs`""
  foreach ($f in 'base','theirs') { $x = [System.IO.File]::ReadAllText("$w\$f").Replace("`r`n", "`n"); if (-not $x.EndsWith("`n")) { $x += "`n" }; [System.IO.File]::WriteAllText("$w\$f", $x, $enc) }
  # lines upstream added (theirs vs base) that are not in ours
  $baseSet = @{}; foreach ($l in [System.IO.File]::ReadAllLines("$w\base")) { $baseSet[$l.Trim()] = 1 }
  $oursSet = @{}; foreach ($l in [System.IO.File]::ReadAllLines("$w\ours")) { $oursSet[$l.Trim()] = 1 }
  $missing = New-Object System.Collections.ArrayList
  foreach ($l in [System.IO.File]::ReadAllLines("$w\theirs")) {
    $t = $l.Trim()
    if ($t -eq '' -or $baseSet.ContainsKey($t) -or $oursSet.ContainsKey($t)) { continue }
    if ($t -match 'speechBubble|profession = "|bounty talisman') { continue }
    [void]$missing.Add($t)
  }
  [void]$report.Add("$($missing.Count)`t$p")
  if ($missing.Count -gt 0) { foreach ($m in $missing | Select-Object -First 6) { $mm = $m; if ($mm.Length -gt 200) { $mm = $mm.Substring(0,200) + '...' }; [void]$report.Add("      + $mm") } }
}
$report | Out-File -Encoding utf8 "$s\research-upstream\canary-conflictcheck.txt"
