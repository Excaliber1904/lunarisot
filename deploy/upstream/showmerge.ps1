param([string[]]$Paths, [int]$MaxLines = 60)
$s = "$(if ($env:LUNARIS_UPSTREAM_WORK) { $env:LUNARIS_UPSTREAM_WORK } else { Join-Path $env:TEMP 'lunaris-upstream' })"
$git = "$PSScriptRoot\..\..\tools\git\cmd\git.exe"
$srv = "$PSScriptRoot\..\..\server"
$w = "$s\research-upstream\_merge"
Set-Location "$s\canary"
$enc = New-Object System.Text.UTF8Encoding($false)
foreach ($p in $Paths) {
  $local = Join-Path $srv ($p -replace '/', '\')
  $ours = [System.IO.File]::ReadAllText($local).Replace("`r`n", "`n"); if (-not $ours.EndsWith("`n")) { $ours += "`n" }
  [System.IO.File]::WriteAllText("$w\ours", $ours, $enc)
  cmd /c "`"$git`" show `"v3.6.1:$p`" > `"$w\base`" 2>nul"
  cmd /c "`"$git`" show `"origin/main:$p`" > `"$w\theirs`""
  foreach ($f in 'base','theirs') { $x = [System.IO.File]::ReadAllText("$w\$f").Replace("`r`n", "`n"); if (-not $x.EndsWith("`n")) { $x += "`n" }; [System.IO.File]::WriteAllText("$w\$f", $x, $enc) }
  Copy-Item "$w\ours" "$w\merged" -Force
  & $git merge-file "$w\merged" "$w\base" "$w\theirs" 2>$null
  "######## $p (conflicts=$LASTEXITCODE) -- diff ours -> merged"
  & $git diff --no-index -U1 "$w\ours" "$w\merged" | Select-Object -Skip 4 -First $MaxLines
}
