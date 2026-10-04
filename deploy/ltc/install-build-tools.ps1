# Installs Visual Studio 2026 Build Tools (the C++ compiler MSVC v145) for our own Lunaris Client build (owner D73,
# 2026-10-04: "Approved, built after the updater ships"; the download and the admin install were approved with it).
# It goes side by side with the Visual Studio 2022 Build Tools in C:\CrystalBuildTools, which it never touches.
# The owner runs it once and clicks Yes on Windows' prompt; the installer runs by itself (about 3-5 GB, 15-30 minutes).
#   powershell -ExecutionPolicy Bypass -File deploy\ltc\install-build-tools.ps1
# What it does: downloads Microsoft's Build Tools installer (https://aka.ms/vs/stable/vs_buildtools.exe, about 4 MB) into
# _downloads\ if it is not there, checks that Microsoft Corporation signed it, and installs only the "Desktop development
# with C++" tools into C:\VS2026BuildTools (no Visual Studio IDE). The licence is Visual Studio's (for an individual
# developer, the Community terms; D73). Afterwards it shows the compiler it installed.
param([string]$InstallPath = 'C:\VS2026BuildTools')
$ErrorActionPreference = 'Stop'
$R = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$boot = "$R\_downloads\vs_buildtools-2026.exe"
if (-not (Test-Path $boot)) {
	"Downloading Microsoft's Build Tools installer ..."
	[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
	Invoke-WebRequest -Uri 'https://aka.ms/vs/stable/vs_buildtools.exe' -OutFile $boot -UseBasicParsing
}
$sig = Get-AuthenticodeSignature $boot
if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch 'O=Microsoft Corporation') {
	throw "the installer at $boot is not signed by Microsoft (status $($sig.Status)): it was not run"
}
"Installer signed by: $($sig.SignerCertificate.Subject -replace ',.*$', '')  ($((Get-Item $boot).VersionInfo.ProductVersion))"
"Installing into ${InstallPath}: click Yes on Windows' prompt. The installer shows its progress and closes when done."
$arguments = @('--installPath', "`"$InstallPath`"", '--add', 'Microsoft.VisualStudio.Workload.VCTools',
	'--add', 'Microsoft.VisualStudio.Component.VC.Tools.x86.x64', '--add', 'Microsoft.VisualStudio.Component.Windows11SDK.26100',
	'--nickname', 'LunarisOT', '--passive', '--norestart', '--wait')
$p = Start-Process -FilePath $boot -ArgumentList $arguments -Verb RunAs -PassThru -Wait
# 0 = done, 3010 = done (a restart is suggested, not needed for building)
"Installer finished with code $($p.ExitCode)"
$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
if (Test-Path $vswhere) {
	# (in brackets: Windows PowerShell 5.1 hands on a JSON list as one object)
	(& $vswhere -all -products * -format json | ConvertFrom-Json) | ForEach-Object { "  {0} {1} in {2}" -f $_.displayName, $_.installationVersion, $_.installationPath }
}
$msvc = Get-ChildItem "$InstallPath\VC\Tools\MSVC" -Directory -ErrorAction SilentlyContinue | Sort-Object Name | Select-Object -Last 1
if ($msvc) { "The compiler: MSVC $($msvc.Name). Tell the client launch chat it is installed." } else { 'The compiler is not there: tell the client launch chat what the installer showed.' }
