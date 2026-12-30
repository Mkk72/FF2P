@echo off
chcp 65001 >nul
setlocal DisableDelayedExpansion
rem Освободить занятый файл, чтобы компилятор мог его перезаписать.
rem
rem ===== Примеры вызова =====
rem
rem Без параметра: FF2P.exe рядом со скриптом
rem   unlock-ff2p.cmd
rem
rem Любая программа или файл
rem   unlock-ff2p.cmd "D:\DevProgramming\RuEn\RuEn.exe"
rem
rem Закрыть и другие программы, которые держат файл (кроме VMware и системных).
rem Несохранённое в них пропадёт!
rem   unlock-ff2p.cmd "D:\DevProgramming\RuEn\RuEn.exe" --kill
rem
rem Перед сборкой, из Delphi: Project - Options - Build Events - Pre-build
rem   call "$(PROJECTDIR)\unlock-ff2p.cmd" "$(OUTPUTPATH)" --no-elevate
rem
rem Мышью: перетащить файл на этот скрипт в Проводнике
rem ==========================
rem
rem Что делает:
rem   1. Ждёт пару секунд: антивирус и VMware часто отпускают файл сами.
rem   2. Закрывает запущенные экземпляры самой программы.
rem   3. Если файл всё ещё занят, переименовывает его в имя.locked-дата-время.exe
rem      и кладёт на прежнее место свободную копию.
rem   Старые .locked- удаляет при следующем запуске, когда их отпустят.
rem   Для .exe так же освобождает .rsm рядом.
rem   --no-elevate    не запрашивать права администратора
rem Код возврата: 0 - свободен, 1 - занят.

set "UNL_SELF=%~f0"
set "UNL_TARGET=%~dp0FF2P.exe"
set "UNL_KILL="
set "UNL_NOELEV="
:args
if "%~1"=="" goto run
if /i "%~1"=="--kill" (set "UNL_KILL=1") else if /i "%~1"=="--no-elevate" (set "UNL_NOELEV=1") else if /i not "%~1"=="--elevated" (set "UNL_TARGET=%~f1")
if /i "%~1"=="--elevated" set "UNL_NOELEV=1"
shift
goto args

:run
powershell -NoProfile -ExecutionPolicy Bypass -Command "$t=[IO.File]::ReadAllText($env:UNL_SELF,[Text.Encoding]::UTF8); $m='#PS'+'-BEGIN'; & ([scriptblock]::Create($t.Substring($t.IndexOf($m))))"
exit /b %errorlevel%

#PS-BEGIN
$ErrorActionPreference = 'Stop'
# Не закрывать никогда: виртуальные машины, оболочка, система, доступ по SSH.
$protected = 'vmware-vmx','vmware','vmware-authd','vmware-tray','explorer','System','svchost','services',
  'lsass','csrss','wininit','winlogon','dwm','sshd','sftp-server'

function Test-Free($path) {
  if (-not [IO.File]::Exists($path)) { return $true }
  try { [IO.File]::Open($path, 'Open', 'ReadWrite', 'None').Close(); return $true } catch { return $false }
}
function Wait-Free($path, $ms) {
  $end = [DateTime]::UtcNow.AddMilliseconds($ms)
  while (-not (Test-Free $path)) {
    if ([DateTime]::UtcNow -ge $end) { return $false }
    Start-Sleep -Milliseconds 200
  }
  return $true
}
function Get-Holders($path) {
  try { @([FileHolders]::Find($path) | ForEach-Object { Get-Process -Id $_ -ErrorAction SilentlyContinue }) } catch { @() }
}
function Stop-Holder($p) {
  Write-Host "  Закрываю $($p.ProcessName), PID $($p.Id)"
  try { Stop-Process -Id $p.Id -Force -ErrorAction Stop } catch { Write-Host "  Не вышло: $($_.Exception.Message)" }
}
function Unlock-One($path) {
  $dir = Split-Path -Parent $path; $leaf = Split-Path -Leaf $path
  $base = [IO.Path]::GetFileNameWithoutExtension($path); $ext = [IO.Path]::GetExtension($path)
  $mask = '^' + [regex]::Escape($base) + '\.locked-\d{8}-\d{6}' + [regex]::Escape($ext) + '$'
  Get-ChildItem -LiteralPath $dir -File | Where-Object { $_.Name -match $mask } | ForEach-Object {
    try { [IO.File]::Delete($_.FullName); Write-Host "Удалён старый $($_.Name)" } catch { }
  }
  if (-not [IO.File]::Exists($path)) { Write-Host "${leaf}: файла нет, мешать нечему."; return $true }
  if (([IO.File]::GetAttributes($path) -band [IO.FileAttributes]::ReadOnly) -ne 0) {
    Write-Host "${leaf}: стоит атрибут «только чтение», снимите его."; return $false
  }
  if (Wait-Free $path 2000) { Write-Host "${leaf}: свободен."; return $true }

  Write-Host "${leaf}: занят."
  # С сетевого диска (внутри VM) полный путь процесса может выглядеть иначе: сверяем имя.
  $root = [IO.Path]::GetPathRoot($path)
  $network = $root.StartsWith('\\') -or ([IO.DriveInfo]$root).DriveType -eq 'Network'
  Get-Process | Where-Object { $_.Path -and ($_.Path -eq $path -or ($network -and (Split-Path -Leaf $_.Path) -eq $leaf)) } |
    ForEach-Object { Stop-Holder $_ }
  if (Wait-Free $path 1500) { Write-Host "${leaf}: свободен."; return $true }

  $holders = Get-Holders $path
  foreach ($h in $holders) { Write-Host "  Держит: $($h.ProcessName), PID $($h.Id)" }
  if ($env:UNL_KILL) {
    $holders | Where-Object { $protected -notcontains $_.ProcessName -and $_.Id -ne $PID } | ForEach-Object { Stop-Holder $_ }
    if (Wait-Free $path 1500) { Write-Host "${leaf}: свободен."; return $true }
  }

  $aside = Join-Path $dir ($base + '.locked-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + $ext)
  try { [IO.File]::Move($path, $aside) }
  catch {
    Write-Host "  Переименовать тоже нельзя: $($_.Exception.Message)"
    if ($holders.ProcessName -contains 'vmware-vmx') {
      Write-Host '  Файл держит VMware через общую папку. Так бывает и тогда, когда программы'
      Write-Host '  в виртуальной машине уже нет в процессах. Закройте в ней отладчик Delphi'
      Write-Host '  или запустите этот же скрипт внутри неё.'
    }
    return $false
  }
  Write-Host "  Занятый файл переименован: $(Split-Path -Leaf $aside)"
  try { [IO.File]::Copy($aside, $path); Write-Host '  На его место положена свободная копия.' }
  catch { Write-Host '  Копию сделать не удалось, но имя свободно: собирать можно.' }
  if (Test-Free $path) { Write-Host "${leaf}: свободен."; return $true }
  Write-Host "${leaf}: снова занят."; return $false
}

try {
  [Console]::OutputEncoding = [Text.Encoding]::UTF8
  Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Text;
public static class FileHolders {
  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
  struct Info {
    public int Pid; public uint TimeLow, TimeHigh;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 256)] public string App;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 64)] public string Service;
    public int Type; public uint Status, Session; public int Restartable;
  }
  [DllImport("rstrtmgr", CharSet = CharSet.Unicode)] static extern int RmStartSession(out uint h, int f, StringBuilder key);
  [DllImport("rstrtmgr", CharSet = CharSet.Unicode)] static extern int RmRegisterResources(uint h, uint n, string[] files, uint a, IntPtr b, uint c, IntPtr d);
  [DllImport("rstrtmgr")] static extern int RmGetList(uint h, out uint need, ref uint n, [In, Out] Info[] list, out uint reasons);
  [DllImport("rstrtmgr")] static extern int RmEndSession(uint h);
  public static int[] Find(string path) {
    uint h, need, n = 128, reasons;
    if (RmStartSession(out h, 0, new StringBuilder(64)) != 0) return new int[0];
    try {
      Info[] list = new Info[n];
      if (RmRegisterResources(h, 1, new[] { path }, 0, IntPtr.Zero, 0, IntPtr.Zero) != 0) return new int[0];
      if (RmGetList(h, out need, ref n, list, out reasons) != 0) return new int[0];
      int[] ids = new int[n];
      for (int i = 0; i < n; i++) ids[i] = list[i].Pid;
      return ids;
    } finally { RmEndSession(h); }
  }
}
'@
  $target = $env:UNL_TARGET
  if (Test-Path -LiteralPath $target -PathType Container) { throw "это папка, нужен файл: $target" }
  if (-not (Test-Path -LiteralPath (Split-Path -Parent $target))) { throw "нет такой папки: $target" }
  Write-Host "Файл: $target"
  $files = @($target)
  if ([IO.Path]::GetExtension($target) -eq '.exe') {
    $rsm = [IO.Path]::ChangeExtension($target, '.rsm')
    if ([IO.File]::Exists($rsm)) { $files += $rsm }
  }
  $ok = $true
  foreach ($f in $files) { if (-not (Unlock-One $f)) { $ok = $false } }
  if ($ok) { Write-Host 'Готово, можно собирать.'; exit 0 }
  $admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
  if (-not $admin -and -not $env:UNL_NOELEV) {
    Write-Host 'Пробую ещё раз с правами администратора...'
    # Внешняя пара кавычек нужна cmd /c: она снимает первую и последнюю.
    $q = [string][char]34; $line = "/c $q$q$($env:UNL_SELF)$q $q$target$q --elevated"
    if ($env:UNL_KILL) { $line += ' --kill' }
    $p = Start-Process -FilePath $env:ComSpec -Verb RunAs -ArgumentList ($line + $q) -Wait -PassThru
    exit $p.ExitCode
  }
  Write-Host 'Файл остался занят.'
  exit 1
} catch { Write-Host "Ошибка: $($_.Exception.Message)"; exit 1 }
