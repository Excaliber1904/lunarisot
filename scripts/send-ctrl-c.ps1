# Sends Ctrl+C to another console process (used to shut Canary down gracefully, with a save).
# Run it in its own powershell.exe: it detaches from its own console to attach to the target's.
param([Parameter(Mandatory)][int]$ProcessId)

Add-Type -Namespace Native -Name Console -MemberDefinition @'
[DllImport("kernel32.dll", SetLastError = true)] public static extern bool FreeConsole();
[DllImport("kernel32.dll", SetLastError = true)] public static extern bool AttachConsole(uint dwProcessId);
[DllImport("kernel32.dll", SetLastError = true)] public static extern bool SetConsoleCtrlHandler(System.IntPtr handler, bool add);
[DllImport("kernel32.dll", SetLastError = true)] public static extern bool GenerateConsoleCtrlEvent(uint dwCtrlEvent, uint dwProcessGroupId);
'@

[Native.Console]::FreeConsole() | Out-Null
if (-not [Native.Console]::AttachConsole([uint32]$ProcessId)) {
	exit 1
}
# Ignore the Ctrl+C ourselves so only the target handles it.
[Native.Console]::SetConsoleCtrlHandler([IntPtr]::Zero, $true) | Out-Null
$ok = [Native.Console]::GenerateConsoleCtrlEvent(0, 0)
Start-Sleep -Milliseconds 500
[Native.Console]::FreeConsole() | Out-Null
if ($ok) { exit 0 } else { exit 1 }
