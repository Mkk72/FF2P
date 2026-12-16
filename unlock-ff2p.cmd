@echo off
setlocal EnableExtensions
set "TARGET=%~dp0FF2P.exe"
echo Stopping processes that may lock FF2P binaries...
powershell -NoProfile -ExecutionPolicy Bypass -Command "$p = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -like 'FF2P*' }; if ($p) { $p | ForEach-Object { Write-Host ('  Stop ' + $_.ProcessName + ' PID ' + $_.Id); try { Stop-Process -Id $_.Id -Force -ErrorAction Stop } catch { Write-Host ('  Failed: ' + $_.Exception.Message) } } } else { Write-Host '  No FF2P processes found.' }"
if not exist "%TARGET%" (
  echo FF2P.exe not found: "%TARGET%"
  exit /b 0
)
call :kill_loaded
call :check
if not errorlevel 1 exit /b 0
net session >nul 2>&1
if errorlevel 1 (
  if /i "%~1"=="--no-elevate" goto :locked
  echo FF2P.exe is still locked. Requesting administrator rights...
  powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs -ArgumentList '--elevated'"
  exit /b
)
call :kill_loaded
call :check
if not errorlevel 1 exit /b 0

:locked
echo FF2P.exe is still locked by another process.
call :vm_hint
echo Close the program that uses "%TARGET%" or run this file as Administrator.
exit /b 1

:vm_hint
set "VMRUN=%ProgramFiles(x86)%\VMware\VMware Workstation\vmrun.exe"
if not exist "%VMRUN%" exit /b 0
powershell -NoProfile -ExecutionPolicy Bypass -Command "$vmrun = '%VMRUN%'; $out = @(& $vmrun list 2>&1 | ForEach-Object { [string]$_ }); $vms = @(); foreach ($line in $out) { if ($line -match '^\s*(.+\.vmx)\s*$') { $vmx = $Matches[1].Trim(); $name = [IO.Path]::GetFileNameWithoutExtension($vmx); try { $m = Select-String -LiteralPath $vmx -Pattern '^displayName\s*=\s*(.+)$' -ErrorAction SilentlyContinue | Select-Object -First 1; if ($m) { $name = $m.Matches[0].Groups[1].Value.Trim().Trim([char]34) } } catch {}; $vms += $name } }; if ($vms.Count -gt 0) { Write-Host ('  VMware VMs with shared host folders are running: ' + ($vms -join ', ')); Write-Host '  A process inside a VM (FF2P.exe or the Delphi debugger) can hold this file: stop it in the VM.' }"
exit /b 0

:kill_loaded
powershell -NoProfile -ExecutionPolicy Bypass -Command "$me = $PID; Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.Id -ne $me } | ForEach-Object { $p = $_; try { if ($p.Modules | Where-Object { $_.FileName -ieq '%TARGET%' }) { Write-Host ('  Stop ' + $p.ProcessName + ' PID ' + $p.Id); Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue } } catch {} }"
exit /b 0

:check
powershell -NoProfile -ExecutionPolicy Bypass -Command "try { $s = [System.IO.File]::Open('%TARGET%', [System.IO.FileMode]::Open, [System.IO.FileAccess]::ReadWrite, [System.IO.FileShare]::None); $s.Close(); Write-Host 'FF2P.exe is free.'; exit 0 } catch { Write-Host 'FF2P.exe is locked.'; exit 1 }"
exit /b %errorlevel%
