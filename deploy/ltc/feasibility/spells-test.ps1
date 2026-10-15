# The Lunaris Client's spell list against the server's spells (chat D, 2026-10-15; spells_test\spells_test.lua says
# what it checks). No server, no client start: LuaJIT reads a build's modules\gamelib\spells.lua.
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\feasibility\spells-test.ps1 [-Client deploy\out\LunarisClient]
param([string]$Client = '')
$R = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$client = if ($Client) { (Resolve-Path $Client).Path } else { "$R\deploy\out\LunarisClient" }
if (-not (Test-Path "$client\modules\gamelib\spells.lua")) { throw "no Lunaris Client build at $client" }
$luajit = "$R\tools\vcpkg\packages\luajit_x64-windows-static-release\tools\luajit\luajit.exe"
$lines = @(& $luajit "$PSScriptRoot\spells_test\spells_test.lua" $client $R)
$code = $LASTEXITCODE
$lines | ForEach-Object { $_ }
$failed = @($lines -match '^FAIL ').Count
if ($code -ne 0 -or $failed -or -not ($lines -match '^DONE ')) { Write-Host "spells-test: FAIL ($([Math]::Max(1, $failed)))"; exit 1 }
Write-Host 'spells-test: PASS'
