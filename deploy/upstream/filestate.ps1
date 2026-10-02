$s = "$(if ($env:LUNARIS_UPSTREAM_WORK) { $env:LUNARIS_UPSTREAM_WORK } else { Join-Path $env:TEMP 'lunaris-upstream' })"
$git = "$PSScriptRoot\..\..\tools\git\cmd\git.exe"
$srv = "$PSScriptRoot\..\..\server"
Set-Location "$s\canary"
$lines = Get-Content "$s\research-upstream\canary-log-files.txt" -Encoding UTF8
$paths = @{}
foreach ($l in $lines) {
  if ($l -like '=== *' -or -not $l.Trim()) { continue }
  $p = ($l -split "`t", 2)[1].Trim()
  if ($p -match '^(data/|data-otservbr-global/|data-canary/|config\.lua\.dist$|schema\.sql$)') { $paths[$p] = 1 }
}
# map of blob sha for v3.6.1 and main via ls-tree (no blob fetch)
function Get-TreeMap($ref) {
  $m = @{}
  & $git ls-tree -r $ref -- data data-otservbr-global data-canary config.lua.dist schema.sql | ForEach-Object {
    $parts = $_ -split "`t", 2
    $meta = $parts[0] -split ' '
    $m[$parts[1]] = $meta[2]
  }
  return $m
}
$tag = Get-TreeMap 'v3.6.1'
$main = Get-TreeMap 'origin/main'
$rows = New-Object System.Collections.ArrayList
foreach ($p in ($paths.Keys | Sort-Object)) {
  $local = Join-Path $srv ($p -replace '/', '\')
  $lsha = ''
  $lshaN = ''
  if (Test-Path $local) {
    $lsha = (& $git hash-object --no-filters $local).Trim()
    # normalized LF version
    $bytes = [System.IO.File]::ReadAllBytes($local)
    $txt = [System.Text.Encoding]::UTF8.GetString($bytes)
    if ($txt.Contains("`r`n")) {
      $tmp = "$s\research-upstream\_tmp_norm"
      $norm = $txt.Replace("`r`n", "`n")
      $enc = New-Object System.Text.UTF8Encoding($false)
      # preserve BOM if present
      if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) { $norm = $norm.TrimStart([char]0xFEFF); [System.IO.File]::WriteAllBytes($tmp, [byte[]](0xEF,0xBB,0xBF) + $enc.GetBytes($norm)) } else { [System.IO.File]::WriteAllText($tmp, $norm, $enc) }
      $lshaN = (& $git hash-object --no-filters $tmp).Trim()
    }
  }
  $t = $tag[$p]; $m = $main[$p]
  $state = 'other'
  if (-not (Test-Path $local)) { if (-not $m) { $state = 'deleted-upstream/absent' } else { $state = 'MISSING-locally' } }
  elseif ($lsha -eq $m -or $lshaN -eq $m) { $state = '=main' }
  elseif ($lsha -eq $t -or $lshaN -eq $t) { $state = '=v3.6.1' }
  elseif (-not $t) { $state = 'new-upstream; local differs' }
  [void]$rows.Add(("{0}`t{1}" -f $state, $p))
}
$rows | Out-File -Encoding utf8 "$s\research-upstream\canary-filestate.txt"
$rows | ForEach-Object { ($_ -split "`t")[0] } | Group-Object | Select-Object Count, Name | Format-Table -AutoSize | Out-String
