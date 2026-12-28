param(
  [ValidateSet('x64', 'x86')]
  [string]$Architecture = 'x64',
  [string]$OutputDir = "",
  [string]$BuildDir = "",
  [string]$HwinfoSource = "",
  [string]$Generator = ""
)

$ErrorActionPreference = 'Stop'

# Pinned lfreist/hwinfo revision (MIT). Update together with LICENSE-hwinfo.txt.
$HwinfoCommit = 'a5f557b600270893df6e18373bea66b82ee37f1e'
$HwinfoUrl = 'https://github.com/lfreist/hwinfo.git'

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RepoRoot = Split-Path -Parent (Split-Path -Parent $ScriptDir)
if (-not $OutputDir) {
  if ($Architecture -eq 'x86') { $OutputDir = Join-Path $RepoRoot 'lib\x86' }
  else { $OutputDir = Join-Path $RepoRoot 'lib' }
}
if (-not $BuildDir) { $BuildDir = Join-Path $env:TEMP ('FF2PSystemInfoBridge-build-' + $Architecture) }
if (-not $HwinfoSource) { $HwinfoSource = Join-Path $env:TEMP 'FF2PSystemInfoBridge-hwinfo' }
$CmakePlatform = if ($Architecture -eq 'x86') { 'Win32' } else { 'x64' }

function Find-CMake {
  $vswhere = 'C:\Program Files (x86)\Microsoft Visual Studio\Installer\vswhere.exe'
  if (Test-Path $vswhere) {
    $install = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath 2>$null | Select-Object -First 1
    if ($install) {
      $candidate = Join-Path $install 'Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe'
      if (Test-Path $candidate) { return $candidate }
    }
  }
  $cmd = Get-Command cmake -ErrorAction SilentlyContinue
  if ($cmd) { return $cmd.Source }
  throw 'cmake.exe not found. Install Visual Studio with Desktop development with C++ or CMake.'
}

$cmake = Find-CMake
if (-not $Generator) {
  $help = & $cmake --help 2>&1 | Out-String
  if ($help -match 'Visual Studio 18 2026') { $Generator = 'Visual Studio 18 2026' }
  elseif ($help -match 'Visual Studio 17 2022') { $Generator = 'Visual Studio 17 2022' }
  else { throw 'No supported Visual Studio CMake generator found.' }
}

if (-not (Test-Path (Join-Path $HwinfoSource 'CMakeLists.txt'))) {
  if (Test-Path $HwinfoSource) { Remove-Item -LiteralPath $HwinfoSource -Recurse -Force }
  & git clone --filter=blob:none $HwinfoUrl $HwinfoSource
  if ($LASTEXITCODE -ne 0) { throw 'git clone hwinfo failed' }
  & git -C $HwinfoSource checkout $HwinfoCommit
  if ($LASTEXITCODE -ne 0) { throw 'git checkout hwinfo commit failed' }
} else {
  $head = & git -C $HwinfoSource rev-parse HEAD 2>$null
  if ($head -ne $HwinfoCommit) {
    & git -C $HwinfoSource fetch origin $HwinfoCommit
    & git -C $HwinfoSource checkout $HwinfoCommit
    if ($LASTEXITCODE -ne 0) { throw 'cannot switch hwinfo checkout to pinned commit' }
  }
}

if (Test-Path $BuildDir) { Remove-Item -LiteralPath $BuildDir -Recurse -Force }
$configureLog = Join-Path $env:TEMP 'FF2PSystemInfoBridge-configure.log'
& $cmake -S $ScriptDir -B $BuildDir -G $Generator -A $CmakePlatform "-DHWINFO_SOURCE_DIR=$HwinfoSource" *> $configureLog
if ($LASTEXITCODE -ne 0) {
  Get-Content -LiteralPath $configureLog -Encoding UTF8 -ErrorAction SilentlyContinue | Write-Host
  throw 'cmake configure failed'
}
$buildLog = Join-Path $env:TEMP 'FF2PSystemInfoBridge-build.log'
& $cmake --build $BuildDir --config Release --target FF2PSystemInfo --parallel *> $buildLog
if ($LASTEXITCODE -ne 0) {
  Get-Content -LiteralPath $buildLog -Encoding UTF8 -ErrorAction SilentlyContinue | Select-Object -Last 60 | Write-Host
  throw 'cmake build failed'
}

$dll = Get-ChildItem -LiteralPath $BuildDir -Recurse -Filter 'FF2PSystemInfo.dll' | Select-Object -First 1
if (-not $dll) { throw 'FF2PSystemInfo.dll was not produced' }
New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
$target = Join-Path $OutputDir 'FF2PSystemInfo.dll'
Copy-Item -LiteralPath $dll.FullName -Destination $target -Force
$item = Get-Item -LiteralPath $target
$hash = (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash.ToLowerInvariant()
Write-Host "Built: $target"
Write-Host "Size:  $($item.Length) bytes"
Write-Host "SHA256: $hash"
