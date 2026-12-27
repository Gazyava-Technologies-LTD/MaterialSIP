<#
.SYNOPSIS
Builds PJSIP (pjproject) and materialsip_core.dll on all available CPU cores
using Visual Studio + CMake + Ninja, caches the resulting DLL into
native/prebuilt/windows-x64/, and runs the native C++ smoke test.
#>
param(
  [string]$PjVersion = '2.18',
  [int]$Jobs = [int]$env:NUMBER_OF_PROCESSORS,
  [switch]$Clean
)

$ErrorActionPreference = 'Stop'
if ($Jobs -lt 1) { $Jobs = 8 }

$RepoRoot = Split-Path -Parent $PSScriptRoot
$ThirdPartyDir = Join-Path $RepoRoot 'native\third_party'
$PjSrcDir = Join-Path $ThirdPartyDir 'pjproject'
$BuildRoot = Join-Path $RepoRoot 'native\build'
$PjBuildDir = Join-Path $BuildRoot 'pjproject-build'
$PjInstallDir = Join-Path $BuildRoot 'pjproject-install'
$CoreSrcDir = Join-Path $RepoRoot 'native\materialsip_core'
$CoreBuildDir = Join-Path $BuildRoot 'core-build'
$PrebuiltDir = Join-Path $RepoRoot 'native\prebuilt\windows-x64'

if ($Clean -and (Test-Path $BuildRoot)) {
  Remove-Item -Recurse -Force $BuildRoot
}

New-Item -ItemType Directory -Force -Path $ThirdPartyDir, $BuildRoot, $PrebuiltDir | Out-Null

# 1. Locate Visual Studio toolchain (vcvars64, cmake, ninja)
$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
if (-not (Test-Path $vswhere)) {
  throw "vswhere.exe not found. Please install Visual Studio with Desktop C++ workload."
}
$vsInstall = & $vswhere -latest -products * -property installationPath
if (-not $vsInstall) {
  throw "No Visual Studio installation detected."
}

$vcvars = Join-Path $vsInstall 'VC\Auxiliary\Build\vcvars64.bat'
$cmakeBin = Join-Path $vsInstall 'Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin'
$ninjaBin = Join-Path $vsInstall 'Common7\IDE\CommonExtensions\Microsoft\CMake\Ninja'

if (-not (Test-Path $vcvars)) {
  throw "vcvars64.bat not found at $vcvars"
}

Write-Host "Using Visual Studio at: $vsInstall (parallel jobs: $Jobs)" -ForegroundColor Cyan

# 2. Fetch pjproject source if absent
if (-not (Test-Path (Join-Path $PjSrcDir 'CMakeLists.txt'))) {
  Write-Host "Cloning pjproject $PjVersion..." -ForegroundColor Cyan
  git clone --depth 1 --branch $PjVersion https://github.com/pjsip/pjproject.git $PjSrcDir
  if ($LASTEXITCODE -ne 0) { throw "Failed to clone pjproject $PjVersion" }
}

# Helper to run commands inside VS x64 developer environment with CMake & Ninja on PATH
function Invoke-VsCmd {
  param([string]$Cmd)
  $tmpBat = Join-Path $BuildRoot '_vs_run.cmd'
  $batBody = "@echo off`r`nset `"PATH=$cmakeBin;$ninjaBin;%PATH%`"`r`ncall `"$vcvars`" >nul`r`nif errorlevel 1 exit /b 1`r`n$Cmd`r`n"
  Set-Content -Path $tmpBat -Value $batBody -Encoding ASCII
  & cmd.exe /c "`"$tmpBat`""
  if ($LASTEXITCODE -ne 0) {
    throw "Command failed with exit code ${LASTEXITCODE}: $Cmd"
  }
}

# 3. Build & install pjproject (static libs, Windows Schannel TLS, WASAPI audio, C++ pjsua2)
if (-not (Test-Path (Join-Path $PjInstallDir 'lib\cmake\Pj\PjConfig.cmake'))) {
  Write-Host "Configuring pjproject $PjVersion with Ninja + Windows Schannel + WASAPI..." -ForegroundColor Cyan
  $pjConfigCmd = @(
    "cmake -S `"$PjSrcDir`" -B `"$PjBuildDir`" -G Ninja",
    "-DCMAKE_BUILD_TYPE=Release",
    "-DCMAKE_C_COMPILER=cl.exe",
    "-DCMAKE_CXX_COMPILER=cl.exe",
    "-DCMAKE_INSTALL_PREFIX=`"$PjInstallDir`"",
    "-DCMAKE_MSVC_RUNTIME_LIBRARY=MultiThreadedDLL",
    "-DBUILD_SHARED_LIBS=OFF",
    "-DPJ_WITH_CXX=ON",
    "-DPJ_BUILD_APPS=OFF",
    "-DBUILD_TESTING=OFF",
    "-DPJLIB_WITH_SSL=schannel",
    "-DPJMEDIA_WITH_VIDEO=OFF",
    "-DPJMEDIA_WITH_AUDIODEV_WASAPI=ON"
  ) -join ' '
  Invoke-VsCmd $pjConfigCmd

  Write-Host "Building pjproject on $Jobs parallel threads..." -ForegroundColor Cyan
  Invoke-VsCmd "cmake --build `"$PjBuildDir`" --parallel $Jobs"
  Invoke-VsCmd "cmake --install `"$PjBuildDir`""
} else {
  Write-Host "Using cached pjproject install at $PjInstallDir" -ForegroundColor Green
}

# 4. Build materialsip_core.dll + smoke test
Write-Host "Configuring and building materialsip_core.dll on $Jobs threads..." -ForegroundColor Cyan
$coreConfigCmd = @(
  "cmake -S `"$CoreSrcDir`" -B `"$CoreBuildDir`" -G Ninja",
  "-DCMAKE_BUILD_TYPE=Release",
  "-DCMAKE_C_COMPILER=cl.exe",
  "-DCMAKE_CXX_COMPILER=cl.exe",
  "-DCMAKE_PREFIX_PATH=`"$PjInstallDir`"",
  "-DCMAKE_MSVC_RUNTIME_LIBRARY=MultiThreadedDLL"
) -join ' '
Invoke-VsCmd $coreConfigCmd
Invoke-VsCmd "cmake --build `"$CoreBuildDir`" --parallel $Jobs"

# 5. Cache DLL into native/prebuilt/windows-x64
$builtDll = Join-Path $CoreBuildDir 'materialsip_core.dll'
if (-not (Test-Path $builtDll)) {
  throw "Expected $builtDll was not produced."
}
Copy-Item -Force $builtDll (Join-Path $PrebuiltDir 'materialsip_core.dll')
Write-Host "Cached DLL -> $(Join-Path $PrebuiltDir 'materialsip_core.dll')" -ForegroundColor Green

# 6. Run native smoke test
$smokeExe = Join-Path $CoreBuildDir 'materialsip_core_smoke.exe'
Write-Host "Running native smoke test..." -ForegroundColor Cyan
& $smokeExe
if ($LASTEXITCODE -ne 0) {
  throw "Native smoke test failed with exit code $LASTEXITCODE"
}
Write-Host "All native PJSIP build & smoke checks PASSED." -ForegroundColor Green
