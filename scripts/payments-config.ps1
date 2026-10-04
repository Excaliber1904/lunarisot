# Which payment settings the local website uses (both files are this PC's own, never committed):
#   mock     payments.mock.local.php: the test stand-in on 127.0.0.1:8099, needed by deploy/tests/p2_payments
#   sandbox  payments.sandbox.local.php: the providers' real sandboxes, with the keys the owner typed in
# Copies the chosen file over payments.local.php (what the website and the stand-in read) and says which providers
# are on and complete. Never prints a key.
#   powershell -ExecutionPolicy Bypass -File scripts\payments-config.ps1 sandbox
param([Parameter(Mandatory)][ValidateSet('mock', 'sandbox')][string]$Use)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent $PSScriptRoot
$active = Join-Path $R 'payments.local.php'
$src = Join-Path $R "payments.$Use.local.php"
if (-not (Test-Path $src)) { throw "Missing $src" }

# payments.local.php edited by hand since the last switch: keep that copy instead of overwriting it
if (Test-Path $active) {
	$hash = (Get-FileHash $active).Hash
	$known = @(Get-ChildItem $R -Filter 'payments.*.local.php' | Where-Object { $_.Name -ne 'payments.local.php' } | ForEach-Object { (Get-FileHash $_.FullName).Hash })
	if ($hash -notin $known) {
		$keep = Join-Path $R ("payments.previous-{0}.local.php" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
		Copy-Item $active $keep
		Write-Host "payments.local.php had changes of its own: kept as $(Split-Path -Leaf $keep)"
	}
}
Copy-Item $src $active -Force

# which providers are on and complete (names and yes/no only)
$check = Join-Path ([IO.Path]::GetTempPath()) 'lunaris-payments-config-check.php'
@'
<?php
$c = require $argv[1];
$need = ['stripe' => ['secret_key', 'webhook_secret'], 'paypal' => ['client_id', 'client_secret', 'webhook_id'], 'nowpayments' => ['api_key', 'ipn_secret']];
echo 'mode: ', $c['mode'] ?? '?', "\n";
foreach ($need as $p => $keys) {
	$cfg = $c['providers'][$p] ?? [];
	$missing = array_values(array_filter($keys, static fn($k) => trim((string)($cfg[$k] ?? '')) === ''));
	$where = isset($c['api_base'][$p]) ? 'the local stand-in' : 'its real ' . (($c['mode'] ?? '') === 'live' ? 'LIVE' : 'sandbox');
	echo str_pad($p, 12), empty($cfg['enabled']) ? 'off' : ($missing ? 'on, but missing: ' . implode(', ', $missing) : 'on, uses ' . $where), "\n";
}
'@ | Set-Content -Path $check -Encoding ASCII
try {
	& "$R\tools\php\php.exe" $check $active
} finally {
	Remove-Item $check -ErrorAction SilentlyContinue
}
Write-Host "The local website now uses payments.$Use.local.php (no restart needed)."
