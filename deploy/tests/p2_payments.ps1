# Phase 2 coins pipeline, end to end (sandbox): the payment mock plays Stripe, PayPal and NOWPayments.
#   1. two rounds of: sandbox payment on the website (Stripe, then PayPal + 30 days of VIP) -> the coins show up in the
#      game -> "Bot Tester 10" buys an item in the in-game store with them -> it is delivered (p2_payments_store.lua)
#   2. a Founder pack bought on the website is delivered in the game after the launch, and taken away again after a
#      refund (p2_founder.lua)
#   3. every website case (p2_payments.php all): duplicate webhooks, bad signatures, refunds, chargebacks, locks, admin,
#      Founder packs
# Needs payments.local.php in sandbox mode pointing at the mock (see deploy/payments.example.php), the website on
# :8080 and the game server. Starts the mock on :8099 if it is not running (and stops it again).
#   powershell -ExecutionPolicy Bypass -File deploy\tests\p2_payments.ps1 [-Restart]
param([switch]$Restart)
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$php = "$R\tools\php\php.exe"
$failed = 0

function Invoke-WebTest([string[]]$arguments) {
	& $php "$PSScriptRoot\p2_payments.php" @arguments
	if ($LASTEXITCODE -ne 0) { $script:failed++ }
}

function Invoke-GameRound([string]$test = 'p2_payments_store') {
	$password = [regex]::Match((Get-Content "$R\setup\bot-accounts.local.sql" -Raw), 'password: (\S+)').Groups[1].Value
	$env:TIBIAOT_BOT_STILL = '1'
	$bot = Start-Process -FilePath $php -ArgumentList "`"$R\setup\bot.php`"", '@bot10', $password, '"Bot Tester 10"', 40 -WindowStyle Hidden -PassThru
	Start-Sleep 4
	try {
		$out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Seconds 25 $test
		$out | ForEach-Object { Write-Host $_ }
		if (($out -match '\] FAIL |\[(error|critical)\]') -or -not ($out -match '\] PASS ')) { $script:failed++ }
	} finally {
		$bot | Wait-Process -Timeout 30 -ErrorAction SilentlyContinue
		if (-not $bot.HasExited) { $bot | Stop-Process -Force }
	}
}

$mock = $null
if (-not (Get-NetTCPConnection -State Listen -LocalPort 8099 -ErrorAction SilentlyContinue)) {
	$mock = Start-Process -FilePath $php -ArgumentList '-S', '127.0.0.1:8099', "`"$PSScriptRoot\payments-mock\router.php`"" -WindowStyle Hidden -PassThru
	Start-Sleep 1
}
if ($Restart) {
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\run.ps1" -Restart -Seconds 5
}
try {
	Invoke-WebTest 'reset'
	Write-Host '== Round 0: website purchase while the character is online with the store open (real client packets)'
	& $php "$PSScriptRoot\p2_store_balance.php"
	if ($LASTEXITCODE -ne 0) { $failed++ }
	Write-Host '== Store offers take any Tibia Coins, non-transferable first'
	Invoke-GameRound 'p2_store_coins'
	Write-Host '== The Store inbox weighs nothing for the player'
	Invoke-GameRound 'p2_store_inbox_weight'
	Invoke-WebTest 'reset'
	Write-Host '== Round 1: Stripe payment, then the in-game store'
	Invoke-WebTest 'pay', 'stripe'
	Invoke-GameRound
	Write-Host '== Round 2: PayPal payment and 30 days of VIP on the website, then the in-game store'
	Invoke-WebTest 'pay', 'paypal'
	Invoke-WebTest 'vip'
	Invoke-GameRound
	Write-Host '== Round 3: Full Moon Founder pack bought on the website, delivered in the game after the launch'
	Invoke-WebTest 'founder-buy'
	Invoke-GameRound 'p2_founder'
	Write-Host '== Round 4: the Founder pack refunded on the website, its items taken away in the game'
	Invoke-WebTest 'founder-refund'
	Invoke-GameRound 'p2_founder'
	Write-Host '== Rounds 5 and 6: VIP ended, two logins: the VIP outfit goes and does not come back'
	Invoke-WebTest 'reset'
	Invoke-GameRound 'p2_vip_end'
	Invoke-GameRound 'p2_vip_end'
	Write-Host '== Website cases'
	Invoke-WebTest 'all'
} finally {
	Invoke-WebTest 'reset'
	if ($mock) { $mock | Stop-Process -Force }
}
Write-Host ("p2_payments: {0}" -f $(if ($failed -eq 0) { 'all passed' } else { "$failed part(s) failed" }))
exit $failed
