# Website check: crawls the MyAAC site (menus + one level deeper), reporting HTTP errors, slow pages
# and PHP errors/warnings printed into pages. Also scans MyAAC's own error logs.
#
#   powershell -ExecutionPolicy Bypass -File scripts\web-crawl-test.ps1 [-Base http://localhost:8080]
param([string]$Base = 'http://localhost:8080', [int]$MaxPages = 150)

$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent $PSScriptRoot
$baseUri = [Uri]$Base
$errorPattern = '(?i)(<b>)?(Fatal error|Parse error|Warning|Notice|Deprecated)(</b>)?:\s|Uncaught |Stack trace:|Whoops\\|SQLSTATE\[|Twig\\Error|Exception:'
$skip = '(?i)/(account/logout|logout)|\.(zip|apk|png|gif|jpe?g|css|js|ico|webp|svg)(\?|$)|^mailto:|^javascript:|#$|/admin/'

$queue = [Collections.Generic.Queue[string]]::new()
$seen = @{}
$queue.Enqueue("$Base/")
$results = @()

while ($queue.Count -and $results.Count -lt $MaxPages) {
	$url = $queue.Dequeue()
	if ($seen.ContainsKey($url)) { continue }
	$seen[$url] = $true
	$sw = [Diagnostics.Stopwatch]::StartNew()
	$status = 0; $html = ''
	try {
		$resp = Invoke-WebRequest -UseBasicParsing -Uri $url -TimeoutSec 30 -MaximumRedirection 3
		$status = [int]$resp.StatusCode; $html = $resp.Content
	} catch {
		if ($_.Exception.Response) { $status = [int]$_.Exception.Response.StatusCode } else { $status = -1 }
	}
	$ms = $sw.ElapsedMilliseconds
	$errs = @([regex]::Matches($html, "$errorPattern[^<]{0,160}") | ForEach-Object { ($_.Value -replace '\s+', ' ').Trim() } | Select-Object -Unique -First 3)
	$title = [regex]::Match($html, '<title>([^<]*)').Groups[1].Value
	$results += [pscustomobject]@{ Status = $status; Ms = $ms; Url = $url.Replace($Base, ''); Title = $title; Errors = ($errs -join ' | ') }

	# Follow same-site links (depth is naturally limited by MaxPages). The tibiacom template quotes its menu links
	# with ' instead of ".
	foreach ($m in [regex]::Matches($html, "href=(?:`"([^`"]+)`"|'([^']+)')")) {
		$href = if ($m.Groups[1].Success) { $m.Groups[1].Value } else { $m.Groups[2].Value }
		$href = [Net.WebUtility]::HtmlDecode($href)
		if ($href -match $skip) { continue }
		try { $abs = [Uri]::new($baseUri, $href) } catch { continue }
		if ($abs.Host -ne $baseUri.Host -or $abs.Port -ne $baseUri.Port) { continue }
		$u = $abs.GetLeftPart([UriPartial]::Query) -replace '/index\.php/', '/'
		if (-not $seen.ContainsKey($u)) { $queue.Enqueue($u) }
	}
}

$results | Sort-Object Url | Format-Table Status, Ms, Url, Title -AutoSize | Out-String -Width 200 | Write-Host
$bad = $results | Where-Object { $_.Status -ne 200 -or $_.Errors }
$slow = $results | Where-Object { $_.Ms -gt 3000 }
Write-Host ("Pages checked: {0}   problems: {1}   slow (>3s): {2}" -f $results.Count, @($bad).Count, @($slow).Count)
foreach ($b in $bad) { Write-Host ("  PROBLEM {0} {1} {2}" -f $b.Status, $b.Url, $b.Errors) -ForegroundColor Red }
foreach ($s in $slow) { Write-Host ("  SLOW {0} ms {1}" -f $s.Ms, $s.Url) -ForegroundColor Yellow }

Write-Host "MyAAC error logs:"
# payments.log is the payments plugin's record of orders and webhooks, not errors
$logs = Get-ChildItem "$R\website\system\logs" -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -notin 'index.html', 'payments.log' -and $_.Length -gt 0 }
if (-not $logs) { Write-Host "  (none)" }
foreach ($l in $logs) { Write-Host "  == $($l.Name)"; Get-Content $l.FullName -Tail 15 | ForEach-Object { Write-Host "    $_" } }
