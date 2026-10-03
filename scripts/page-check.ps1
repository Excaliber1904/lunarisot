# Page check: loads pages in headless Microsoft Edge at each width (1280 = desktop; a width under 800 = a phone:
# mobile viewport and a phone user agent) and reports horizontal page scroll, things that stick out of their box,
# JS errors, failed requests and requests to other hosts, with a full-page screenshot of each. Only GETs pages: it
# never logs in or submits a form. Talks to Edge over the Chrome DevTools Protocol, so there is nothing to install.
#
#   powershell -ExecutionPolicy Bypass -File scripts\page-check.ps1 -Urls /,events,moonhunts [-Widths 1280,375]
#       [-UrlFile pages.txt] [-Out logs\page-check-x] [-BaseUrl http://127.0.0.1:8080] [-MaxHeight 6000]
#       [-TimeoutSec 30] [-SettleMs 800] [-MinOverflowPx 1] [-SaveHtml] [-Cookie "PHPSESSID=..."]
#
# -Urls / -UrlFile (one per line, # = comment): paths on -BaseUrl or full URLs. MyAAC writes <base href> from its
# site_url (here http://localhost:8080): with another host name in -BaseUrl the page's fonts load cross-origin and fail
# (CORS errors), so prefer the site_url host. Output in -Out (default logs\page-check-<time>): <slug>-<width>.png,
# results.json (per page and width), summary.txt (one line each, FLAG = something to look at) and with -SaveHtml
# <slug>.html (the page as rendered at the first width, for grepping).
param(
	[string[]]$Urls = @(),
	[string]$UrlFile = '',
	[string[]]$Widths = @('1280', '375'),
	[string]$Out = '',
	[string]$BaseUrl = 'http://127.0.0.1:8080',
	[int]$MaxHeight = 6000,
	[int]$TimeoutSec = 30,
	[int]$SettleMs = 800,
	[int]$MinOverflowPx = 1,
	[switch]$SaveHtml,
	# "name=value" set for -BaseUrl's host before the first page, e.g. a session cookie from a scripted login to check
	# pages behind a login (the tool itself still never logs in or submits a form)
	[string]$Cookie = ''
)

$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent $PSScriptRoot

# powershell -File passes "a,b" as ONE string: split the lists here. URLs split on commas only (paths may hold spaces).
[int[]]$widthList = @($Widths | ForEach-Object { $_ -split '[,\s]+' } | Where-Object { $_ })
$urlList = @($Urls | ForEach-Object { $_ -split ',' })
if ($UrlFile) { $urlList += @(Get-Content $UrlFile | Where-Object { $_ -notmatch '^\s*#' }) }
$urlList = @($urlList | ForEach-Object { "$_".Trim() } | Where-Object { $_ } | Select-Object -Unique)
if (-not $urlList.Count) { throw 'No pages given: use -Urls or -UrlFile' }
if (-not $Out) { $Out = Join-Path $R ('logs\page-check-' + (Get-Date -Format 'yyyyMMdd-HHmmss')) }
New-Item -ItemType Directory -Force $Out | Out-Null
$Out = (Resolve-Path $Out).Path
$edgeExe = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe") |
	Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $edgeExe) { throw 'Microsoft Edge (msedge.exe) not found' }

# .NET's own JSON reader/writer: fast, no depth limit, and copes with multi-MB screenshot messages
Add-Type -AssemblyName System.Web.Extensions
$json = New-Object Web.Script.Serialization.JavaScriptSerializer
$json.MaxJsonLength = [int]::MaxValue
$json.RecursionLimit = 512

# Runs in the page after it loaded.
# (a) horizontal page scroll: document width > window.innerWidth + 1.
# (b) what visibly sticks out: an element whose visible part (its box when it draws something - background, border,
#     shadow, image, form field - else its text and visible children) ends more than MinOverflowPx right of its
#     parent's padding box (parent = nearest ancestor that is not inline), and a box (overflow visible) whose own
#     text runs past its right edge. Skipped: anything inside an ancestor that clips or scrolls sideways on purpose
#     (overflow-x not visible), elements not displayed, hidden or of zero size with nothing visible, decoration
#     parked left of the page, and positioned decoration without content (background-image corners, edges and
#     shadows that overlap a border by design: counted in decorativeSkipped). Largest first, 15 listed.
# (c) a picture covered by a positioned badge or ribbon next to it (covered=N in the summary, details in results.json).
# Also the HTTP status, the viewport meta tag, the page scale, and every request and link to another host.
$checkJs = @'
(() => {
  try {
    const MIN = __MIN__;
    const de = document.documentElement, body = document.body, vw = window.innerWidth;
    const out = { status: 0, title: document.title, innerWidth: vw, clientWidth: de.clientWidth,
      scrollWidth: de.scrollWidth, scrollHeight: de.scrollHeight, horizontalScroll: de.scrollWidth > vw + 1,
      viewportMeta: null, pageScale: window.visualViewport ? Math.round(visualViewport.scale * 1000) / 1000 : 1,
      compatMode: document.compatMode, baseHost: new URL(document.baseURI).host, overflowCount: 0,
      decorativeSkipped: 0, overflow: [], externalRequests: [], outboundLinks: [] };
    const vm = document.querySelector('meta[name="viewport"]');
    if (vm) out.viewportMeta = vm.getAttribute('content');
    const nav = performance.getEntriesByType('navigation')[0];
    if (nav && nav.responseStatus) out.status = nav.responseStatus;

    const styles = new Map();
    const style = e => { let s = styles.get(e); if (!s) { s = getComputedStyle(e); styles.set(e, s); } return s; };
    const name = e => {
      let s = e.tagName.toLowerCase();
      if (e.id) s += '#' + e.id;
      const c = typeof e.className === 'string' ? e.className.trim() : '';
      if (c) s += '.' + c.split(/\s+/).slice(0, 2).join('.');
      return s;
    };
    const path = el => {
      const parts = [];
      for (let e = el; e && e.nodeType === 1 && e !== body && parts.length < 4; e = e.parentElement) {
        parts.unshift(name(e));
        if (e.id) break;
      }
      return parts.join(' > ');
    };
    const short = t => (t || '').trim().replace(/\s+/g, ' ').slice(0, 40);
    const skipTag = /^(SCRIPT|STYLE|NOSCRIPT|BR|WBR|OPTION|OPTGROUP|TEMPLATE|LINK|META|TITLE)$/;
    const replaced = /^(IMG|SVG|CANVAS|VIDEO|IFRAME|INPUT|SELECT|TEXTAREA|BUTTON|OBJECT|EMBED|PROGRESS|METER)$/;
    const clear = c => c === 'transparent' || /^rgba\(.*,\s*0\)$/.test(c);
    const paints = (el, cs) => replaced.test(el.tagName) || cs.backgroundImage !== 'none' || !clear(cs.backgroundColor) ||
      cs.boxShadow !== 'none' || ['Top', 'Right', 'Bottom', 'Left'].some(s => parseFloat(cs['border' + s + 'Width']) > 0 &&
      !/none|hidden/.test(cs['border' + s + 'Style']) && !clear(cs['border' + s + 'Color']));
    const pads = new Map();
    const padRight = p => {
      if (p === de) return de.clientWidth;
      if (pads.has(p)) return pads.get(p);
      const pr = p.getBoundingClientRect();
      const v = p.clientWidth > 0 ? pr.left + p.clientLeft + p.clientWidth : pr.right;
      pads.set(p, v);
      return v;
    };
    const ownText = el => {   // right edge of the element's own (direct) text
      let right = -Infinity, text = '';
      for (const n of el.childNodes) {
        if (n.nodeType !== 3 || !n.textContent.trim()) continue;
        const range = document.createRange();
        range.selectNodeContents(n);
        const rr = range.getBoundingClientRect();
        if ((rr.width || rr.height) && rr.right > right) { right = rr.right; text = n.textContent; }
      }
      return { right, text };
    };
    const clips = new Map();   // element -> it or an ancestor below body clips/scrolls sideways
    const inClipper = el => {
      const chain = []; let r = false;
      for (let e = el.parentElement; e && e !== body && e !== de; e = e.parentElement) {
        if (clips.has(e)) { r = clips.get(e); break; }
        chain.push(e);
        if (style(e).overflowX !== 'visible') { r = true; break; }
      }
      chain.forEach(e => clips.set(e, r));
      return r;
    };
    const boxParent = el => {   // inline and display:contents parents have no box width of their own
      let p = el.parentElement;
      while (p && p !== de && /^(inline|contents)$/.test(style(p).display)) p = p.parentElement;
      return p;
    };
    const decorative = (el, cs) => cs.position !== 'static' && !replaced.test(el.tagName) && !el.textContent.trim() &&
      !el.querySelector('img,svg,canvas,video,iframe,input,select,textarea,button,object,embed');

    // One pass, children first (reverse document order): each element's visible right edge (vr) is its own box if it
    // draws one, its own text and its children's vr. What sticks out is listed once, where it sticks out: the part
    // past the box is not passed on to the parent (nor decoration's), so containers are not listed again for it.
    const els = body ? [...body.querySelectorAll('*')] : [];
    const vrOf = new Map();
    const found = [];
    for (let i = els.length - 1; i >= 0; i--) {
      const el = els[i];
      if (skipTag.test(el.tagName) || (el instanceof SVGElement && !(el instanceof SVGSVGElement))) continue;
      const cs = style(el);
      if (cs.display === 'none') continue;
      const r = el.getBoundingClientRect();
      // zero-size elements only count through what they show (e.g. floats in a container of height 0)
      const shown = cs.visibility !== 'hidden', sized = r.width >= 1 && r.height >= 1;
      const listable = shown && !inClipper(el) && !((cs.position === 'absolute' || cs.position === 'fixed') && r.right <= 0);
      let inner = -Infinity;
      for (const c of el.children) {
        const v = vrOf.get(c);
        if (v !== undefined && style(c).position !== 'fixed' && v > inner) inner = v;
      }
      const t = shown ? ownText(el) : { right: -Infinity, text: '' };
      let textRight = t.right;
      if (cs.overflowX === 'visible' && el.clientWidth > 0) {
        const boxRight = r.left + el.clientLeft + el.clientWidth;
        if (t.right > boxRight + MIN) {
          if (listable) found.push({ i, kind: 'text overflows', path: path(el), right: Math.round(t.right),
            parentRight: Math.round(boxRight), by: Math.round(t.right - boxRight), parent: name(el), text: short(t.text) });
          textRight = boxRight;
        }
      }
      inner = Math.max(inner, textRight);
      if (cs.overflowX !== 'visible') inner = Math.min(inner, padRight(el));
      let vr = Math.max(shown && sized && paints(el, cs) ? r.right : -Infinity, inner);
      const p = cs.position === 'fixed' ? de : boxParent(el);
      if (p && vr > -Infinity) {
        const pRight = padRight(p);
        if (vr > pRight + MIN) {
          if (decorative(el, cs)) { if (listable) out.decorativeSkipped++; }
          else if (listable) found.push({ i, kind: 'sticks out', path: path(el), right: Math.round(vr),
            parentRight: Math.round(pRight), by: Math.round(vr - pRight), parent: name(p), text: short(el.textContent) });
          vr = pRight;
        }
      }
      vrOf.set(el, vr);
    }
    found.sort((a, b) => b.by - a.by || a.i - b.i);
    found.forEach(f => delete f.i);
    out.overflowCount = found.length;
    out.overflow = found.slice(0, 15);

    // (c) a picture covered by something laid on it: a positioned sibling, painted above it, that draws a box or a
    //     picture of its own (a badge, a ribbon) whose box overlaps the picture's by more than MIN px both ways
    //     (2026-10-03: the Today box's badges sat on the creature). Text-only overlays (an item's count), layers painted
    //     below it and invisible pictures (opacity 0: a checkbox's tick before it is ticked) are left alone.
    const covered = [];
    const zOf = cs => (cs.zIndex === 'auto' ? 0 : parseInt(cs.zIndex, 10));
    const above = (sib, cs, pic, ps) => {   // the sibling is painted over the picture
      if (ps.position === 'static') return zOf(cs) >= 0;   // in-flow content is painted under positioned layers
      if (zOf(cs) !== zOf(ps)) return zOf(cs) > zOf(ps);
      return !!(pic.compareDocumentPosition(sib) & Node.DOCUMENT_POSITION_FOLLOWING);
    };
    document.querySelectorAll('img, svg, canvas, video').forEach(pic => {
      if (pic instanceof SVGElement && !(pic instanceof SVGSVGElement)) return;
      const ps = style(pic), pr = pic.getBoundingClientRect();
      if (ps.display === 'none' || ps.visibility === 'hidden' || parseFloat(ps.opacity) === 0 || pr.width < 8 || pr.height < 8 || !pic.parentElement) return;
      for (const sib of pic.parentElement.children) {
        if (sib === pic) continue;
        const cs = style(sib);
        if (!/^(absolute|fixed)$/.test(cs.position) || cs.display === 'none' || cs.visibility === 'hidden' || parseFloat(cs.opacity) === 0 || !above(sib, cs, pic, ps)) continue;
        if (!paints(sib, cs) && !sib.querySelector('img,svg,canvas,video')) continue;
        const sr = sib.getBoundingClientRect();
        const w = Math.min(pr.right, sr.right) - Math.max(pr.left, sr.left), h = Math.min(pr.bottom, sr.bottom) - Math.max(pr.top, sr.top);
        if (w > MIN && h > MIN) covered.push({ path: path(pic), by: name(sib), w: Math.round(w), h: Math.round(h) });
      }
    });
    out.coveredCount = covered.length;
    out.covered = covered.slice(0, 10);

    const ownHosts = new Set([location.hostname, 'localhost', '127.0.0.1', '[::1]']);
    const other = (u, set) => {
      try {
        const x = new URL(u, document.baseURI);
        if (/^https?:$/.test(x.protocol) && !ownHosts.has(x.hostname)) set.add(x.href.slice(0, 200));
      } catch (e) { }
    };
    const req = new Set(), links = new Set();
    performance.getEntriesByType('resource').forEach(e => other(e.name, req));
    document.querySelectorAll('script[src],img[src],iframe[src],source[src],video[src],audio[src],embed[src],link[href]')
      .forEach(e => { if (e.tagName !== 'LINK' || /stylesheet|icon|preload|prefetch|font/i.test(e.rel)) other(e.getAttribute('src') || e.getAttribute('href'), req); });
    document.querySelectorAll('a[href],form[action]').forEach(e => other(e.getAttribute('href') || e.getAttribute('action'), links));
    out.externalRequests = [...req].slice(0, 60);
    out.outboundLinks = [...links].slice(0, 60);
    return out;
  } catch (e) {
    return { checkError: String(e && e.stack || e) };
  }
})()
'@
$checkJs = $checkJs.Replace('__MIN__', [string]$MinOverflowPx)
$eagerJs = @'
(async () => {
  const lazy = [...document.querySelectorAll('img[loading="lazy"]')];
  lazy.forEach(i => { i.loading = 'eager'; });
  const done = i => i.complete ? null : new Promise(r => { i.addEventListener('load', r, { once: true }); i.addEventListener('error', r, { once: true }); });
  await Promise.race([Promise.all(lazy.map(done)), new Promise(r => setTimeout(r, 5000))]);
  return lazy.length;
})()
'@

# --- DevTools connection: one websocket; replies matched by id, events handled or skipped -------------------------
$script:ws = $null
$script:nextId = 0
$script:rxBuf = New-Object byte[] 1048576
$script:rxMem = New-Object IO.MemoryStream
$script:rxTask = $null
$script:page = $null        # the record of the page being checked: its events are written there
$script:loaded = @{}        # loader ids that reached their load event

function Send-Cdp([string]$method, $params = @{}) {
	$script:nextId++
	$bytes = [Text.Encoding]::UTF8.GetBytes($json.Serialize(@{ id = $script:nextId; method = $method; params = $params }))
	$script:ws.SendAsync([ArraySegment[byte]]::new($bytes), [Net.WebSockets.WebSocketMessageType]::Text, $true,
		[Threading.CancellationToken]::None).Wait()
	return $script:nextId
}

# One whole message (a message can arrive in several frames), or $null when none completed in time. A receive still
# running at the timeout is kept for the next call: cancelling it would abort the websocket.
function Receive-Cdp([int]$timeoutMs) {
	$sw = [Diagnostics.Stopwatch]::StartNew()
	while ($true) {
		if (-not $script:rxTask) {
			$script:rxTask = $script:ws.ReceiveAsync([ArraySegment[byte]]::new($script:rxBuf), [Threading.CancellationToken]::None)
		}
		$left = [int][Math]::Max(0, $timeoutMs - $sw.ElapsedMilliseconds)
		if (-not $script:rxTask.Wait($left)) { return $null }
		$res = $script:rxTask.Result
		$script:rxTask = $null
		if ($res.MessageType -eq [Net.WebSockets.WebSocketMessageType]::Close) { throw 'Edge closed the DevTools connection' }
		$script:rxMem.Write($script:rxBuf, 0, $res.Count)
		if ($res.EndOfMessage) {
			$text = [Text.Encoding]::UTF8.GetString($script:rxMem.ToArray())
			$script:rxMem.SetLength(0)
			return $text
		}
	}
}

function Add-Note($list, [string]$text) {
	$text = ($text -replace '\s+', ' ').Trim()
	if ($text.Length -gt 300) { $text = $text.Substring(0, 300) + '...' }
	if ($list.Count -lt 30 -and -not $list.Contains($text)) { [void]$list.Add($text) }
}

# Only the events the check needs are parsed; all others are skipped unread.
function Receive-Event([string]$text) {
	$m = [regex]::Match($text, '^\{"method":"([A-Za-z.]+)"')
	if (-not $m.Success) { return }
	switch ($m.Groups[1].Value) {
		'Page.lifecycleEvent' {
			# the load event of one navigation (Page.loadEventFired carries no loader id, so a late one from the page
			# before could be taken for the new page)
			if ($text.Contains('"name":"load"')) { $script:loaded[$json.DeserializeObject($text)['params']['loaderId']] = $true }
		}
		'Runtime.exceptionThrown' {
			if (-not $script:page) { return }
			$d = $json.DeserializeObject($text)['params']['exceptionDetails']
			$msg = if ($d['exception'] -and $d['exception']['description']) { ($d['exception']['description'] -split "`n")[0] } else { $d['text'] }
			Add-Note $script:page.jsErrors ("exception: $msg (" + $d['url'] + ':' + ([int]$d['lineNumber'] + 1) + ')')
		}
		'Runtime.consoleAPICalled' {
			if (-not $script:page) { return }
			$p = $json.DeserializeObject($text)['params']
			if ($p['type'] -ne 'error') { return }
			$words = @($p['args'] | ForEach-Object { if ($null -ne $_['value']) { $_['value'] } else { $_['description'] } })
			$at = if ($p['stackTrace'] -and @($p['stackTrace']['callFrames']).Count) { $f = @($p['stackTrace']['callFrames'])[0]; " ($($f['url']):$([int]$f['lineNumber'] + 1))" } else { '' }
			Add-Note $script:page.jsErrors ('console.error: ' + ($words -join ' ') + $at)
		}
		'Log.entryAdded' {
			if (-not $script:page) { return }
			$e = $json.DeserializeObject($text)['params']['entry']
			if ($e['level'] -ne 'error') { return }
			if ($e['source'] -eq 'network') { Add-Note $script:page.failedRequests ($e['text'] + ' ' + $e['url']) }
			else { Add-Note $script:page.jsErrors ($e['source'] + ': ' + $e['text'] + ' ' + $e['url']) }
		}
		'Page.javascriptDialogOpening' {
			# an alert/confirm would block the page: answer it and note it
			Send-Cdp 'Page.handleJavaScriptDialog' @{ accept = $true } | Out-Null
			if ($script:page) { Add-Note $script:page.jsErrors ('dialog: ' + $json.DeserializeObject($text)['params']['message']) }
		}
	}
}

# Sends a command and returns its result; events that arrive meanwhile are handled.
function Invoke-Cdp([string]$method, $params = @{}, [int]$timeoutMs = 30000) {
	$id = Send-Cdp $method $params
	$prefix = '{"id":' + $id + ','
	$sw = [Diagnostics.Stopwatch]::StartNew()
	while ($sw.ElapsedMilliseconds -lt $timeoutMs) {
		$text = Receive-Cdp ([int]($timeoutMs - $sw.ElapsedMilliseconds))
		if ($null -eq $text) { break }
		if ($text.StartsWith($prefix)) {
			$msg = $json.DeserializeObject($text)
			if ($msg['error']) { throw "$method failed: $($msg['error']['message'])" }
			return $msg['result']
		}
		if ($text.StartsWith('{"method"')) { Receive-Event $text }
	}
	throw "$method got no answer within $timeoutMs ms"
}

# Handles events for up to $ms, returning early (true) once $until holds.
function Wait-Cdp([long]$ms, [scriptblock]$until) {
	$sw = [Diagnostics.Stopwatch]::StartNew()
	while ($true) {
		if ($until -and (& $until)) { return $true }
		$left = $ms - $sw.ElapsedMilliseconds
		if ($left -le 0) { return $false }
		$text = Receive-Cdp ([int][Math]::Min($left, 250))
		if ($text -and $text.StartsWith('{"method"')) { Receive-Event $text }
	}
}

# --- helpers --------------------------------------------------------------------------------------------------------
function Get-FullUrl([string]$u) {
	if ($u -match '^[a-z][a-z0-9+.-]*://') { return $u }
	return $BaseUrl.TrimEnd('/') + '/' + $u.TrimStart('/')
}

function Get-Slug([string]$u) {
	$p = [Uri]::UnescapeDataString(($u -replace '^[a-z][a-z0-9+.-]*://[^/]+', '')).ToLowerInvariant()
	$s = ($p -replace '[^a-z0-9]+', '-').Trim('-')
	if (-not $s) { $s = 'home' }
	if ($s.Length -gt 80) { $s = $s.Substring(0, 80).Trim('-') }
	return $s
}

# The Edge started here and every process below it (renderers, GPU, crashpad): msedge.exe processes found by parent
# id and started after it, so other Edge windows and reused process ids never match.
function Get-EdgeTree([int]$rootId, [datetime]$since) {
	$all = @(Get-CimInstance Win32_Process -Filter "Name = 'msedge.exe'" | Where-Object { $_.CreationDate -ge $since.AddSeconds(-2) })
	$ids = New-Object Collections.Generic.List[int]
	$queue = New-Object Collections.Generic.Queue[int]
	$queue.Enqueue($rootId)
	while ($queue.Count) {
		$p = $queue.Dequeue()
		foreach ($c in $all) {
			$cid = [int]$c.ProcessId
			if ([int]$c.ParentProcessId -eq $p -and -not $ids.Contains($cid) -and $cid -ne $rootId) { $ids.Add($cid); $queue.Enqueue($cid) }
		}
	}
	return $ids.ToArray()
}

function Format-Line($r) {
	$flag = if ("$($r.status)" -ne '200' -or $r.horizontalScroll -or $r.overflowCount -or $r.coveredCount -or $r.jsErrors.Count -or
		$r.failedRequests.Count -or $r.timedOut -or $r.error) { 'FLAG' } else { 'ok  ' }
	$path = $r.url
	if ($path.StartsWith($BaseUrl.TrimEnd('/'))) { $path = $path.Substring($BaseUrl.TrimEnd('/').Length) }
	$most = if (@($r.overflow).Count) { '(' + @($r.overflow)[0]['by'] + 'px)' } else { '' }
	$extra = ''
	if ($r.width -lt 800 -and -not $r.viewportMeta) { $extra += ' no-viewport-meta' }
	if ($r.pageScale -and [double]$r.pageScale -lt 1) { $extra += ' scale=' + $r.pageScale }
	if ($r.coveredCount) { $extra += ' covered=' + $r.coveredCount + ' (' + @($r.covered)[0]['path'] + ' under ' + @($r.covered)[0]['by'] + ')' }
	if ($r.timedOut) { $extra += ' TIMEOUT' }
	if ($r.error) { $extra += ' ERROR: ' + $r.error }
	'{0} {1,4} {2,-4} scroll={3,-3} {4,5}/{5,-5} overflow={6,-10} js={7,-2} failed={8,-2} ext={9,-2} {10,6} ms  {11}{12}' -f $flag,
		$r.width, $r.status, $(if ($r.horizontalScroll) { 'YES' } else { 'no' }), $r.scrollWidth, $r.innerWidth,
		("$($r.overflowCount)$most"), $r.jsErrors.Count, $r.failedRequests.Count, @($r.externalRequests).Count, $r.loadMs, $path, $extra
}

function Test-Page([string]$u, [int]$w, [string]$slug, [bool]$withHtml) {
	$rec = [ordered]@{
		url = (Get-FullUrl $u); width = $w; status = $null; title = ''; horizontalScroll = $false; scrollWidth = 0
		innerWidth = 0; clientWidth = 0; viewportMeta = $null; pageScale = 1; compatMode = ''; baseHost = ''; overflowCount = 0
		decorativeSkipped = 0; overflow = @(); coveredCount = 0; covered = @(); jsErrors = (New-Object Collections.ArrayList)
		failedRequests = (New-Object Collections.ArrayList); externalRequests = @(); outboundLinks = @()
		contentWidth = 0; contentHeight = 0; screenshot = ''; html = ''; loadMs = 0; timedOut = $false; error = $null
	}
	$script:page = $rec
	$sw = [Diagnostics.Stopwatch]::StartNew()
	try {
		$nav = Invoke-Cdp 'Page.navigate' @{ url = [string]$rec.url } ($TimeoutSec * 1000)
		if ($nav['errorText']) { $rec.status = $nav['errorText'] }
		$loader = [string]$nav['loaderId']
		$rec.timedOut = -not (Wait-Cdp ($TimeoutSec * 1000 - $sw.ElapsedMilliseconds) { $script:loaded.ContainsKey($loader) })
		$rec.loadMs = $sw.ElapsedMilliseconds
		if ($rec.timedOut) { try { Invoke-Cdp 'Page.stopLoading' | Out-Null } catch { } }
		Wait-Cdp $SettleMs $null | Out-Null
		# pictures the page loads lazily (loading="lazy") are loaded now, at most 5 s: a visitor scrolls to them, the
		# full-page screenshot does not, and the checks (a covered picture) need their size (2026-10-03: the Today box
		# far down a phone's front page showed empty frames)
		try { Invoke-Cdp 'Runtime.evaluate' @{ expression = $eagerJs; awaitPromise = $true; returnByValue = $true } 15000 | Out-Null } catch { }

		$v = (Invoke-Cdp 'Runtime.evaluate' @{ expression = $checkJs; returnByValue = $true } 60000)['result']['value']
		if ($v['checkError']) { $rec.error = 'check script: ' + $v['checkError'] }
		else {
			foreach ($k in 'title', 'horizontalScroll', 'scrollWidth', 'innerWidth', 'clientWidth', 'viewportMeta', 'pageScale',
				'compatMode', 'baseHost', 'overflowCount', 'decorativeSkipped', 'overflow', 'coveredCount', 'covered', 'externalRequests', 'outboundLinks') { $rec[$k] = $v[$k] }
			if (-not $rec.status) { $rec.status = $v['status'] }
		}

		# full-page screenshot: the content size, at most MaxHeight pixels tall
		$lm = Invoke-Cdp 'Page.getLayoutMetrics'
		$size = if ($lm['cssContentSize']) { $lm['cssContentSize'] } else { $lm['contentSize'] }
		$rec.contentWidth = [int][Math]::Ceiling([double]$size['width'])
		$rec.contentHeight = [int][Math]::Ceiling([double]$size['height'])
		$clip = @{ x = 0; y = 0; width = [Math]::Max($rec.contentWidth, 1); height = [Math]::Max([Math]::Min($rec.contentHeight, $MaxHeight), 1); scale = 1 }
		$shot = Invoke-Cdp 'Page.captureScreenshot' @{ format = 'png'; captureBeyondViewport = $true; clip = $clip } 120000
		$rec.screenshot = "$slug-$w.png"
		[IO.File]::WriteAllBytes((Join-Path $Out $rec.screenshot), [Convert]::FromBase64String($shot['data']))

		if ($withHtml) {
			$html = (Invoke-Cdp 'Runtime.evaluate' @{ expression = 'document.documentElement.outerHTML'; returnByValue = $true } 60000)['result']['value']
			$rec.html = "$slug.html"
			[IO.File]::WriteAllText((Join-Path $Out $rec.html), [string]$html, (New-Object Text.UTF8Encoding $false))
		}
	} catch {
		$rec.error = $_.Exception.Message
	} finally {
		$script:page = $null
	}
	return $rec
}

# --- run ------------------------------------------------------------------------------------------------------------
$edge = $null; $edgeStart = Get-Date; $profileDir = $null
$results = New-Object Collections.ArrayList
try {
	$l = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback, 0)
	$l.Start(); $port = $l.LocalEndpoint.Port; $l.Stop()
	$profileDir = Join-Path ([IO.Path]::GetTempPath()) ('page-check-edge-' + [guid]::NewGuid().ToString('N'))
	# The fresh profile never fills in forms: Edge can sign in with the Windows account and sync its saved e-mails and
	# passwords even into a new profile (seen 2026-10-02: a saved e-mail and password in the login boxes' screenshots).
	New-Item -ItemType Directory -Force (Join-Path $profileDir 'Default') | Out-Null
	[IO.File]::WriteAllText((Join-Path $profileDir 'Default\Preferences'), '{"autofill":{"enabled":false,"profile_enabled":false,"credit_card_enabled":false},"credentials_enable_service":false,"credentials_enable_autosignin":false,"profile":{"password_manager_enabled":false},"signin":{"allowed":false},"sync":{"requested":false}}', (New-Object Text.UTF8Encoding $false))
	$edgeStart = Get-Date
	# --disable-extensions: extensions installed for every profile (e.g. Grammarly) would inject their own scripts
	$edge = Start-Process -FilePath $edgeExe -PassThru -WindowStyle Hidden -ArgumentList @('--headless=new',
		"--remote-debugging-port=$port", "--user-data-dir=`"$profileDir`"", '--no-first-run', '--no-default-browser-check',
		'--disable-extensions', '--disable-sync', 'about:blank')

	# the page target's websocket address, once Edge's DevTools answer
	$wc = New-Object Net.WebClient
	$wc.Proxy = $null
	$target = $null
	$deadline = (Get-Date).AddSeconds(30)
	while (-not $target) {
		try { $target = @($json.DeserializeObject($wc.DownloadString("http://127.0.0.1:$port/json/list")) | Where-Object { $_['type'] -eq 'page' })[0] } catch { }
		if (-not $target) {
			if ((Get-Date) -gt $deadline) { throw "Edge's DevTools did not answer on port $port" }
			Start-Sleep -Milliseconds 300
		}
	}
	$script:ws = New-Object Net.WebSockets.ClientWebSocket
	[void]$script:ws.ConnectAsync([Uri]$target['webSocketDebuggerUrl'], [Threading.CancellationToken]::None).Wait(15000)
	if ($script:ws.State -ne [Net.WebSockets.WebSocketState]::Open) { throw 'Could not connect to the DevTools websocket' }

	foreach ($m in 'Page.enable', 'Runtime.enable', 'Log.enable') { Invoke-Cdp $m | Out-Null }
	Invoke-Cdp 'Page.setLifecycleEventsEnabled' @{ enabled = $true } | Out-Null
	if ($Cookie -match '^([^=;\s]+)=([^;\s]*)$') {
		Invoke-Cdp 'Network.enable' | Out-Null
		$set = Invoke-Cdp 'Network.setCookie' @{ name = $Matches[1]; value = $Matches[2]; url = $BaseUrl; path = '/' }
		if (-not $set['success']) { throw 'Could not set the cookie given with -Cookie' }
	} elseif ($Cookie) {
		throw '-Cookie takes one "name=value"'
	}
	# keep every resource in the timing list (the default keeps 250), so the list of other hosts is complete
	Invoke-Cdp 'Page.addScriptToEvaluateOnNewDocument' @{ source = 'try { performance.setResourceTimingBufferSize(100000) } catch (e) { }' } | Out-Null
	$desktopUa = ((Invoke-Cdp 'Browser.getVersion')['userAgent']) -replace 'Headless', ''
	$major = [regex]::Match($desktopUa, 'Chrome/(\d+)').Groups[1].Value
	$phoneUa = "Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/$major.0.0.0 Mobile Safari/537.36 EdgA/$major.0.0.0"

	$slugOf = @{}; $used = @{}
	foreach ($u in $urlList) {
		$s = Get-Slug $u; $n = $s; $i = 2
		while ($used.ContainsKey($n)) { $n = "$s-$i"; $i++ }
		$used[$n] = $true; $slugOf[$u] = $n
	}
	Write-Host ("page-check: {0} pages x {1} widths on {2} (Edge {3}), output {4}" -f $urlList.Count, $widthList.Count, $BaseUrl, $major, $Out)
	foreach ($w in $widthList) {
		$phone = $w -lt 800
		Invoke-Cdp 'Emulation.setDeviceMetricsOverride' @{ width = [int]$w; height = $(if ($phone) { 812 } else { 900 }); deviceScaleFactor = 1; mobile = $phone } | Out-Null
		Invoke-Cdp 'Emulation.setUserAgentOverride' @{ userAgent = $(if ($phone) { $phoneUa } else { $desktopUa }) } | Out-Null
		foreach ($u in $urlList) {
			$rec = Test-Page $u $w $slugOf[$u] ($SaveHtml -and $w -eq $widthList[0])
			[void]$results.Add($rec)
			Write-Host (Format-Line $rec)
		}
	}
} finally {
	# Close only the Edge started here (its PID and the processes it started) and remove its profile, also after an
	# error or Ctrl+C.
	if ($edge) {
		$tree = @(Get-EdgeTree $edge.Id $edgeStart)
		if ($script:ws -and $script:ws.State -eq [Net.WebSockets.WebSocketState]::Open) { try { Send-Cdp 'Browser.close' | Out-Null } catch { } }
		try { [void]$edge.WaitForExit(5000) } catch { }
		if (-not $edge.HasExited) { try { $edge.Kill() } catch { } }
		$tree = @($tree + @(Get-EdgeTree $edge.Id $edgeStart) | Select-Object -Unique)
		foreach ($id in $tree) { try { Stop-Process -Id $id -Force -ErrorAction Stop } catch { } }
		for ($i = 0; $i -lt 20 -and @($tree | Where-Object { Get-Process -Id $_ -ErrorAction SilentlyContinue }).Count; $i++) { Start-Sleep -Milliseconds 250 }
	}
	if ($script:ws) { $script:ws.Dispose() }
	if ($profileDir -and (Test-Path $profileDir)) {
		for ($i = 0; $i -lt 20; $i++) { try { [IO.Directory]::Delete($profileDir, $true); break } catch { Start-Sleep -Milliseconds 500 } }
		if (Test-Path $profileDir) { Write-Warning "Could not remove Edge's temporary profile $profileDir" }
	}
}

# results.json and summary.txt, ordered by page, then width
$order = @{}; for ($i = 0; $i -lt $urlList.Count; $i++) { $order[(Get-FullUrl $urlList[$i])] = $i }
$sorted = @($results | Sort-Object { $order[$_.url] }, { [array]::IndexOf($widthList, [int]$_.width) })
$utf8 = New-Object Text.UTF8Encoding $false
[IO.File]::WriteAllText((Join-Path $Out 'results.json'), (ConvertTo-Json -InputObject $sorted -Depth 10), $utf8)
$lines = @($sorted | ForEach-Object { Format-Line $_ })
$flagged = @($lines | Where-Object { $_.StartsWith('FLAG') }).Count
$head = "page-check {0}  base {1}  widths {2}  checks {3}  flagged {4}  (overflow=N(largest px); FLAG = status not 200, page scroll, overflow, a covered picture, JS error, failed request, timeout)" -f (Get-Date -Format 'yyyy-MM-dd HH:mm'), $BaseUrl, ($widthList -join ','), $lines.Count, $flagged
# pages whose <base href> names another host than -BaseUrl load their fonts cross-origin (CORS errors in the results)
$otherBase = @($sorted | Where-Object { $_.baseHost -and $_.url.StartsWith($BaseUrl.TrimEnd('/')) -and $_.baseHost -ne ([Uri]$BaseUrl).Authority } | ForEach-Object { $_.baseHost } | Select-Object -Unique)
if ($otherBase.Count) { $head += "`r`nNOTE: the site's <base href> uses $($otherBase -join ', '), not $(([Uri]$BaseUrl).Authority): fonts load cross-origin and fail. Run again with -BaseUrl http://$($otherBase[0])" }
[IO.File]::WriteAllText((Join-Path $Out 'summary.txt'), (@($head) + $lines -join "`r`n") + "`r`n", $utf8)
Write-Host $head
