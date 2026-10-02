param([string]$LogFile, [string]$OutFile)
$lines = Get-Content $LogFile -Encoding UTF8
$commits = @()
$cur = $null
foreach ($l in $lines) {
  if ($l -like '=== *') {
    if ($cur) { $commits += $cur }
    $p = $l.Substring(4).Split('|', 4)
    $cur = [pscustomobject]@{ sha = $p[0]; date = $p[1]; author = $p[2]; title = $p[3]; files = New-Object System.Collections.ArrayList }
  } elseif ($l.Trim() -ne '' -and $cur) {
    [void]$cur.files.Add($l.Trim())
  }
}
if ($cur) { $commits += $cur }
$out = New-Object System.Text.StringBuilder
$i = 0
foreach ($c in $commits) {
  $i++
  $areas = @{}
  foreach ($f in $c.files) {
    $path = ($f -split "`t", 2)[1]
    $parts = $path.Split('/')
    $key = $parts[0]
    if ($parts.Count -gt 2 -and ($parts[0] -in 'src','data','data-otservbr-global','data-canary','modules','mods','.github','tests','docs')) { $key = $parts[0] + '/' + $parts[1] }
    if ($areas.ContainsKey($key)) { $areas[$key]++ } else { $areas[$key] = 1 }
  }
  $areaStr = ($areas.GetEnumerator() | Sort-Object Name | ForEach-Object { "$($_.Name)($($_.Value))" }) -join ', '
  [void]$out.AppendLine(("#{0} {1} {2} [{3}] {4}" -f $i, $c.sha, $c.date, $c.files.Count, $c.title))
  [void]$out.AppendLine("   areas: $areaStr")
  if ($c.files.Count -le 25) { foreach ($f in $c.files) { [void]$out.AppendLine("     $f") } }
}
$out.ToString() | Out-File -Encoding utf8 $OutFile
