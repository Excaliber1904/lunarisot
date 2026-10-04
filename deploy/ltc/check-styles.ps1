# Every property a style's state changes ($hover, $pressed, $disabled, $dragging...) must also be set by the style
# itself or a style it builds on: when a state ends, OTClient puts back only the properties the base style has
# (UIWidget::updateStyle), so any other one stays as the state left it. Found in the Helper (D48): "Eat Any Food" kept
# the disabled look (opacity 0.6) after it was enabled again; one drag left the Helper's window see-through, one click
# left a dark button's text 1 px low. OTClient's own styles set those in the base (Button: opacity, text-offset).
# Reads every .otui of a client folder for the styles and reports only in our files (the overlay's and those our own
# fixes change). Exit 1 with the list.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\check-styles.ps1 [-Client deploy\out\helper2\LunarisClient]
# deploy\ltc\build-ltc.ps1 runs it on its stage (step 4c): the build stops on a finding.
param([string]$Client = '', [string]$Overlay = "$PSScriptRoot\client")
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$root = if ($Client) { (Resolve-Path $Client).Path } else { "$R\deploy\out\LunarisClient" }
$overlayRoot = (Resolve-Path $Overlay).Path

# one .otui file as a tree of lines: { Tag, Value, Line, Children } (a "Name < Base" line keeps its text as Tag)
function Read-Otui([string]$path) {
	$top = [pscustomobject]@{ Tag = ''; Indent = -1; Children = New-Object Collections.ArrayList }
	$stack = New-Object Collections.ArrayList
	[void]$stack.Add($top)
	$n = 0
	foreach ($raw in [IO.File]::ReadAllLines($path)) {
		$n++
		$trimmed = $raw.Trim()
		if ($trimmed -eq '' -or $trimmed.StartsWith('//')) { continue }
		$indent = ($raw.Length - $raw.TrimStart().Length) + ([regex]::Matches($raw.Substring(0, $raw.Length - $raw.TrimStart().Length), "`t").Count)
		$colon = $trimmed.IndexOf(':')
		$isProperty = $colon -gt 0 -and $trimmed -notmatch '^[A-Za-z0-9_]+\s*<'
		$node = [pscustomobject]@{
			Tag = if ($isProperty) { $trimmed.Substring(0, $colon).Trim() } else { $trimmed }
			IsProperty = $isProperty
			Indent = $indent
			Line = $n
			Children = New-Object Collections.ArrayList
		}
		while ($stack[$stack.Count - 1].Indent -ge $indent) { $stack.RemoveAt($stack.Count - 1) }
		[void]$stack[$stack.Count - 1].Children.Add($node)
		[void]$stack.Add($node)
	}
	return $top
}

# the properties a widget node sets itself (not its states or events); "!text" and "text" are one property
function Get-OwnProperties($node) {
	$set = @{}
	foreach ($child in $node.Children) {
		if ($child.IsProperty -and -not $child.Tag.StartsWith('$') -and -not $child.Tag.StartsWith('@') -and -not $child.Tag.StartsWith('&')) {
			$set[$child.Tag.TrimStart('!')] = $true
		}
	}
	return $set
}

# every style of the client: name -> { Base, Node, File }
$styles = @{}
$files = Get-ChildItem $root -Recurse -File -Filter *.otui
$trees = @{}
foreach ($file in $files) {
	$tree = Read-Otui $file.FullName
	$trees[$file.FullName] = $tree
	foreach ($node in $tree.Children) {
		if ($node.Tag -match '^([A-Za-z0-9_]+)\s*<\s*([A-Za-z0-9_]+)$') {
			$styles[$Matches[1]] = [pscustomobject]@{ Base = $Matches[2]; Node = $node; File = $file.FullName }
		}
	}
}

# what a style sets, with every style it builds on (a C++ class such as UIButton sets nothing)
$inherited = @{}
function Get-StyleProperties([string]$name, [int]$depth = 0) {
	if ($inherited.ContainsKey($name)) { return $inherited[$name] }
	$set = @{}
	$style = $styles[$name]
	if ($style -and $depth -lt 30) {
		if ($style.Base -ne $name) { foreach ($k in (Get-StyleProperties $style.Base ($depth + 1)).Keys) { $set[$k] = $true } }
		foreach ($k in (Get-OwnProperties $style.Node).Keys) { $set[$k] = $true }
	}
	$inherited[$name] = $set
	return $set
}

$findings = New-Object Collections.ArrayList
# a widget node (a style, or a widget declared inside one): each state's properties must be in what it sets
function Test-Widget($node, [string]$base, [string]$file, [string]$label) {
	$have = @{}
	foreach ($k in (Get-StyleProperties $base).Keys) { $have[$k] = $true }
	foreach ($k in (Get-OwnProperties $node).Keys) { $have[$k] = $true }
	# a pair such as $checked and $!checked: one of them is always on, so what both set is always set
	$states = @{}
	foreach ($child in $node.Children) {
		if ($child.IsProperty -and $child.Tag.StartsWith('$')) { $states[($child.Tag -replace '\s+', ' ')] = Get-OwnProperties $child }
	}
	foreach ($child in $node.Children) {
		# ($mobile and $!mobile never change while the client runs, a phone is a phone: nothing to put back after them)
		if ($child.IsProperty -and ($child.Tag -replace '\s+', '') -in '$mobile', '$!mobile') { continue }
		if ($child.IsProperty -and $child.Tag.StartsWith('$')) {
			$tag = $child.Tag -replace '\s+', ' '
			$pair = if ($tag -match '^\$!([A-Za-z]+)$') { '$' + $Matches[1] } elseif ($tag -match '^\$([A-Za-z]+)$') { '$!' + $Matches[1] } else { '' }
			foreach ($prop in $child.Children) {
				$key = $prop.Tag.TrimStart('!')
				$covered = $pair -and $states.ContainsKey($pair) -and $states[$pair].ContainsKey($key)
				if ($prop.IsProperty -and -not $prop.Tag.StartsWith('@') -and -not $have.ContainsKey($key) -and -not $covered) {
					[void]$findings.Add(("{0}:{1} {2} {3}: sets {4}, which the style never sets (it stays after the state)" -f $file, $prop.Line, $label, $child.Tag, $prop.Tag))
				}
			}
		} elseif (-not $child.IsProperty) {
			# a widget declared inside: its own style is the line's name
			$childBase = ($child.Tag -split '\s')[0]
			Test-Widget $child $childBase $file ("$label > " + $childBase)
		}
	}
}

# ours: the overlay's files and the OTClient files our own fixes change (deploy/ltc/fixes/*.diff)
$ours = @{}
foreach ($diff in Get-ChildItem "$PSScriptRoot\fixes" -Filter *.diff -ErrorAction SilentlyContinue) {
	foreach ($m in (Select-String -Path $diff.FullName -Pattern '^\+\+\+ b/(.+\.otui)\s*$')) { $ours[$m.Matches[0].Groups[1].Value.Replace('/', '\')] = $true }
}
$checked = 0
foreach ($file in $files) {
	$rel = $file.FullName.Substring($root.Length + 1)
	if (-not $ours.ContainsKey($rel) -and -not (Test-Path (Join-Path $overlayRoot $rel))) { continue }
	$checked++
	foreach ($node in $trees[$file.FullName].Children) {
		if ($node.Tag -match '^([A-Za-z0-9_]+)\s*<\s*([A-Za-z0-9_]+)$') {
			$name = $Matches[1]
			# (the style's own properties and those of the style it builds on)
			Test-Widget $node $styles[$name].Base $rel $name
		} elseif (-not $node.IsProperty) {
			Test-Widget $node (($node.Tag -split '\s')[0]) $rel $node.Tag
		}
	}
}
if ($findings.Count -gt 0) {
	$findings | ForEach-Object { $_ }
	"$($findings.Count) state propert$(if ($findings.Count -eq 1) { 'y' } else { 'ies' }) the base never sets, in $checked of our .otui files"
	exit 1
}
"styles: every state's properties are set by the style itself ($checked of our .otui files, $($files.Count) read)"
