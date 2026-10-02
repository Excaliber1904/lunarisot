param([string]$LogFile, [string]$AnnFile, [string]$OutTable, [string]$OutFiles)
. $AnnFile
$lines = Get-Content $LogFile -Encoding UTF8
$commits = @()
$cur = $null
foreach ($l in $lines) {
  if ($l -like '=== *') {
    if ($cur) { $commits += $cur }
    $p = $l.Substring(4).Split('|', 4)
    $cur = [pscustomobject]@{ sha = $p[0]; date = $p[1]; author = $p[2]; title = $p[3]; files = New-Object System.Collections.ArrayList }
  } elseif ($l.Trim() -ne '' -and $cur) { [void]$cur.files.Add($l.Trim()) }
}
if ($cur) { $commits += $cur }

function Short-Files($files) {
  $paths = $files | ForEach-Object { ($_ -split "`t", 2)[1] }
  if ($paths.Count -le 4) { return (($paths | ForEach-Object { '`' + $_ + '`' }) -join ', ') }
  $areas = [ordered]@{}
  foreach ($p in $paths) {
    $parts = $p.Split('/')
    $k = $parts[0]
    if ($parts.Count -gt 2 -and $parts[0] -in 'src','data','data-otservbr-global','modules','.github','tests','docs','mods') { $k = $parts[0] + '/' + $parts[1] }
    if ($areas.Contains($k)) { $areas[$k]++ } else { $areas[$k] = 1 }
  }
  return (($areas.GetEnumerator() | ForEach-Object { "$($_.Key) ($($_.Value))" }) -join ', ')
}

$tbl = New-Object System.Text.StringBuilder
$fil = New-Object System.Text.StringBuilder
$i = 0
$counts = @{}
foreach ($c in $commits) {
  $i++
  $a = $ann[$c.sha]
  if (-not $a) { throw "no annotation for $($c.sha)" }
  $f = $a.Split(';', 6)
  $cls = $f[0]; if ($counts.ContainsKey($cls)) { $counts[$cls]++ } else { $counts[$cls] = 1 }
  $pr = ''
  $title = $c.title
  if ($title -match '\(#(\d+)\)\s*$') { $pr = '#' + $Matches[1]; $title = ($title -replace '\s*\(#\d+\)\s*$', '') }
  $title = $title.Replace('|', '/')
  $fs = (Short-Files $c.files).Replace('|', '/')
  [void]$tbl.AppendLine(("| {0} | {1} | {2} | {3} | {4} | {5} | {6} | {7} | {8} | {9} | **{10}** | {11} |" -f $i, $c.sha.Substring(0,8), $c.date, $title, $pr, $fs, $cls, $f[1], $f[2], $f[3], $f[4], $f[5].Replace('|','/')))
  [void]$fil.AppendLine("### $i. ``$($c.sha.Substring(0,8))`` $($c.title)")
  [void]$fil.AppendLine("")
  $npc = @($c.files | Where-Object { $_ -match "`tdata-otservbr-global/npc/" })
  $other = @($c.files | Where-Object { $_ -notmatch "`tdata-otservbr-global/npc/" })
  if ($npc.Count -gt 12) {
    [void]$fil.AppendLine("- data-otservbr-global/npc/*.lua: $($npc.Count) files (" + (($npc | ForEach-Object { ($_ -split "`t")[0] } | Group-Object | ForEach-Object { "$($_.Name)=$($_.Count)" }) -join ', ') + ")")
  } else { $other = $c.files }
  foreach ($x in $other) { $p = $x -split "`t", 2; [void]$fil.AppendLine("- $($p[0]) ``$($p[1])``") }
  [void]$fil.AppendLine("")
}
[IO.File]::WriteAllText($OutTable, $tbl.ToString(), (New-Object Text.UTF8Encoding $false))
[IO.File]::WriteAllText($OutFiles, $fil.ToString(), (New-Object Text.UTF8Encoding $false))
$counts.GetEnumerator() | Sort-Object Name | ForEach-Object { "$($_.Name)=$($_.Value)" }
