# Puts Canary v3.6.1's official exe back as server\canary.exe (D54/D55: our own build with the wheel's fixes is the
# other one; build-canary.ps1 -Install kept the official as server\canary-official-3.6.1.exe). Canary must be stopped.
#   powershell -ExecutionPolicy Bypass -File deploy\canary\use-official.ps1
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$officialSha = '323bd60b82950893a31b8ef37c5f3122dbe2414f6017373edc34a19274d8b9b0'
$backup = "$R\server\canary-official-3.6.1.exe"
if (-not (Test-Path $backup)) { throw "no $backup (server\canary.exe is still the official one)" }
if ((Get-FileHash $backup -Algorithm SHA256).Hash.ToLower() -ne $officialSha) { throw "$backup is not the official v3.6.1 exe" }
if (Get-Process canary -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$R\server\canary.exe" }) { throw 'Canary is running: stop it first (tell the owner)' }
Copy-Item $backup "$R\server\canary.exe" -Force
if (Test-Path "$R\server\canary-official-3.6.1.pdb") { Copy-Item "$R\server\canary-official-3.6.1.pdb" "$R\server\canary.pdb" -Force }
"server\canary.exe is the official v3.6.1 exe again"
