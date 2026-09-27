@echo off
title Canary server log (close this window any time - the server keeps running)
powershell -NoProfile -ExecutionPolicy Bypass -Command "$log = Get-ChildItem '%~dp0logs\canary-*.log' -Exclude *.err.log | Sort-Object LastWriteTime | Select-Object -Last 1; if ($log) { Write-Host ('Showing ' + $log.Name) -ForegroundColor Cyan; Get-Content $log.FullName -Tail 60 -Wait } else { Write-Host 'No Canary log yet - start the server first.' }"
pause
