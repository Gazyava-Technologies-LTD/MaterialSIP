<#
.SYNOPSIS
Cross-compiles native PJSIP (pjproject 2.18) + MbedTLS + Opus + Google Oboe
and libmaterialsip_core.so for Android ABIs (arm64-v8a, armeabi-v7a, x86_64)
using Android NDK + CMake + Ninja, caching stripped .so files into
native/prebuilt/android/<abi>/libmaterialsip_core.so.
#>
param(
  [string[]]$Abis = @('arm64-v8a', 'armeabi-v7a', 'x86_64'),
  [int]$AndroidApi = 24,
  [string]$PjVersion = '2.18',
  [string]$MbedTlsVersion = 'v3.6.3',
  [string]$OpusVersion = 'v1.5.2',
  [string]$OboeVersion = '1.9.3',
  [string]$NdkPath = '',
  [int]$Jobs = [int]$env:NUMBER_OF_PROCESSORS,
  [switch]$Clean
)

$ErrorActionPreference = 'Stop'
if ($Jobs -lt 1) { $Jobs = 8 }

$RepoRoot = Split-Path -Parent $PSScriptRoot
$ThirdPartyDir = Join-Path $RepoRoot 'native\third_party'
$PjSrcDir = Join-Path $ThirdPartyDir 'pjproject'
$MbedTlsSrcDir = Join-Path $ThirdPartyDir 'mbedtls'
$OpusSrcDir = Join-Path $ThirdPartyDir 'opus'
$OboeSrcDir = Join-Path $ThirdPartyDir 'oboe'
$CoreSrcDir = Join-Path $RepoRoot 'native\materialsip_core'
$BuildRoot = Join-Path $RepoRoot 'native\build\android'
$PrebuiltRoot = Join-Path $RepoRoot 'native\prebuilt\android'

if ($Clean -and (Test-Path $BuildRoot)) {
  Remove-Item -Recurse -Force $BuildRoot
}
New-Item -ItemType Directory -Force -Path $ThirdPartyDir, $BuildRoot, $PrebuiltRoot | Out-Null

# 1. Locate Android NDK
if ([string]::IsNullOrWhiteSpace($NdkPath)) {
  $candidates = @()
  if ($env:ANDROID_NDK_HOME) { $candidates += $env:ANDROID_NDK_HOME }
  if ($env:ANDROID_NDK_ROOT) { $candidates += $env:ANDROID_NDK_ROOT }
  foreach ($sdkRoot in @($env:ANDROID_HOME, $env:ANDROID_SDK_ROOT, 'D:\Progs\AndroidSDK', "$env:LOCALAPPDATA\Android\Sdk")) {
    if ($sdkRoot -and (Test-Path (Join-Path $sdkRoot 'ndk'))) {
      $ndkVersions = Get-ChildItem (Join-Path $sdkRoot 'ndk') -Directory | Sort-Object Name -Descending
      foreach ($v in $ndkVersions) { $candidates += $v.FullName }
    }
  }
  foreach ($c in $candidates) {
    if ($c -and (Test-Path (Join-Path $c 'build\cmake\android.toolchain.cmake'))) {
      $NdkPath = $c
      break
    }
  }
}
if ([string]::IsNullOrWhiteSpace($NdkPath)) {
  throw 'Android NDK not found. Set ANDROID_NDK_HOME or pass -NdkPath.'
}
$ToolchainFile = (Join-Path $NdkPath 'build\cmake\android.toolchain.cmake') -replace '\\', '/'
$LlvmBinDir = Join-Path $NdkPath 'toolchains\llvm\prebuilt\windows-x86_64\bin'
$LlvmStrip = Join-Path $LlvmBinDir 'llvm-strip.exe'
$LlvmReadelf = Join-Path $LlvmBinDir 'llvm-readelf.exe'

# 2. Locate CMake >= 3.28 and Ninja
$CmakeExe = $null
$NinjaExe = $null

$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
if (Test-Path $vswhere) {
  $vsInstall = & $vswhere -latest -products * -property installationPath
  if ($vsInstall) {
    $vsCmake = Join-Path $vsInstall 'Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe'
    $vsNinja = Join-Path $vsInstall 'Common7\IDE\CommonExtensions\Microsoft\CMake\Ninja\ninja.exe'
    if (Test-Path $vsCmake) { $CmakeExe = $vsCmake }
    if (Test-Path $vsNinja) { $NinjaExe = $vsNinja }
  }
}
if (-not $CmakeExe) {
  $cmd = Get-Command cmake -ErrorAction SilentlyContinue
  if ($cmd) { $CmakeExe = $cmd.Source }
}
if (-not $NinjaExe) {
  $cmd = Get-Command ninja -ErrorAction SilentlyContinue
  if ($cmd) { $NinjaExe = $cmd.Source }
}
if (-not $CmakeExe -or -not $NinjaExe) {
  throw "CMake (>= 3.28) and Ninja are required. Found CMake=$CmakeExe, Ninja=$NinjaExe"
}

Write-Host "NDK:   $NdkPath" -ForegroundColor Cyan
Write-Host "CMake: $CmakeExe" -ForegroundColor Cyan
Write-Host "Ninja: $NinjaExe" -ForegroundColor Cyan
Write-Host "ABIs:  $($Abis -join ', ') (API $AndroidApi, jobs: $Jobs)" -ForegroundColor Cyan

function Invoke-Checked {
  param([string]$Exe, [string[]]$CmdArgs)
  & $Exe @CmdArgs
  if ($LASTEXITCODE -ne 0) {
    throw "Command failed ($LASTEXITCODE): $Exe $($CmdArgs -join ' ')"
  }
}

# 3. Fetch third-party sources if absent
if (-not (Test-Path (Join-Path $PjSrcDir 'CMakeLists.txt'))) {
  Write-Host "Cloning pjproject $PjVersion..." -ForegroundColor Cyan
  Invoke-Checked 'git' @('clone', '--depth', '1', '--branch', $PjVersion, 'https://github.com/pjsip/pjproject.git', $PjSrcDir)
}
if (-not (Test-Path (Join-Path $MbedTlsSrcDir 'CMakeLists.txt'))) {
  Write-Host "Cloning mbedtls $MbedTlsVersion..." -ForegroundColor Cyan
  Invoke-Checked 'git' @('clone', '--depth', '1', '--branch', $MbedTlsVersion, '--recurse-submodules', '--shallow-submodules', 'https://github.com/Mbed-TLS/mbedtls.git', $MbedTlsSrcDir)
}
if (-not (Test-Path (Join-Path $OpusSrcDir 'CMakeLists.txt'))) {
  Write-Host "Cloning opus $OpusVersion..." -ForegroundColor Cyan
  Invoke-Checked 'git' @('clone', '--depth', '1', '--branch', $OpusVersion, 'https://github.com/xiph/opus.git', $OpusSrcDir)
}
if (-not (Test-Path (Join-Path $OboeSrcDir 'CMakeLists.txt'))) {
  Write-Host "Cloning oboe $OboeVersion..." -ForegroundColor Cyan
  Invoke-Checked 'git' @('clone', '--depth', '1', '--branch', $OboeVersion, 'https://github.com/google/oboe.git', $OboeSrcDir)
}

# Enable pthread threading directly in mbedtls_config.h so both MbedTLS and
# downstream PJSIP headers agree on struct layouts (e.g. mbedtls_entropy_context).
$mbedCfgFile = Join-Path $MbedTlsSrcDir 'include\mbedtls\mbedtls_config.h'
$mbedCfgText = Get-Content -Path $mbedCfgFile -Raw
$mbedCfgText = $mbedCfgText -replace '(?m)^//#define MBEDTLS_THREADING_C\b', '#define MBEDTLS_THREADING_C'
$mbedCfgText = $mbedCfgText -replace '(?m)^//#define MBEDTLS_THREADING_PTHREAD\b', '#define MBEDTLS_THREADING_PTHREAD'
Set-Content -Path $mbedCfgFile -Value $mbedCfgText -NoNewline -Encoding ASCII

foreach ($abi in $Abis) {
  Write-Host "`n==================== Building Android ABI: $abi ====================" -ForegroundColor Yellow
  $abiRoot = Join-Path $BuildRoot $abi
  $depsInstall = Join-Path $abiRoot 'deps-install'
  $pjInstall = Join-Path $abiRoot 'pjproject-install'
  $outAbiDir = Join-Path $PrebuiltRoot $abi
  New-Item -ItemType Directory -Force -Path $abiRoot, $depsInstall, $pjInstall, $outAbiDir | Out-Null

  $depsCmake = $depsInstall -replace '\\', '/'
  $pjInstallCmake = $pjInstall -replace '\\', '/'
  $ninjaCmake = $NinjaExe -replace '\\', '/'

  $commonAndroidArgs = @(
    '-G', 'Ninja',
    "-DCMAKE_MAKE_PROGRAM=$ninjaCmake",
    "-DCMAKE_TOOLCHAIN_FILE=$ToolchainFile",
    "-DANDROID_ABI=$abi",
    "-DANDROID_PLATFORM=android-$AndroidApi",
    '-DANDROID_STL=c++_static',
    '-DCMAKE_BUILD_TYPE=Release',
    '-DBUILD_SHARED_LIBS=OFF',
    '-DCMAKE_POSITION_INDEPENDENT_CODE=ON',
    '-DCMAKE_POLICY_VERSION_MINIMUM=3.5'
  )

  # 3a. MbedTLS (static, thread-safe)
  if (-not (Test-Path (Join-Path $depsInstall 'lib\cmake\MbedTLS\MbedTLSConfig.cmake'))) {
    Write-Host "[$abi] Building MbedTLS $MbedTlsVersion..." -ForegroundColor Cyan
    $mbedBuild = Join-Path $abiRoot 'mbedtls-build'
    $mbedArgs = @(
      '-S', $MbedTlsSrcDir,
      '-B', $mbedBuild
    ) + $commonAndroidArgs + @(
      "-DCMAKE_INSTALL_PREFIX=$depsCmake",
      '-DENABLE_TESTING=OFF',
      '-DENABLE_PROGRAMS=OFF',
      '-DMBEDTLS_FATAL_WARNINGS=OFF',
      '-DUSE_SHARED_MBEDTLS_LIBRARY=OFF',
      '-DUSE_STATIC_MBEDTLS_LIBRARY=ON'
    )
    Invoke-Checked $CmakeExe $mbedArgs
    Invoke-Checked $CmakeExe @('--build', $mbedBuild, '--parallel', "$Jobs")
    Invoke-Checked $CmakeExe @('--install', $mbedBuild)
  } else {
    Write-Host "[$abi] Using cached MbedTLS" -ForegroundColor Green
  }

  # 3b. Opus (static)
  if (-not (Test-Path (Join-Path $depsInstall 'lib\libopus.a'))) {
    Write-Host "[$abi] Building Opus $OpusVersion..." -ForegroundColor Cyan
    $opusBuild = Join-Path $abiRoot 'opus-build'
    $opusArgs = @(
      '-S', $OpusSrcDir,
      '-B', $opusBuild
    ) + $commonAndroidArgs + @(
      "-DCMAKE_INSTALL_PREFIX=$depsCmake",
      '-DOPUS_BUILD_SHARED_LIBRARY=OFF',
      '-DOPUS_BUILD_PROGRAMS=OFF',
      '-DOPUS_BUILD_TESTING=OFF',
      '-DOPUS_INSTALL_PKG_CONFIG_MODULE=OFF',
      '-DOPUS_INSTALL_CMAKE_CONFIG_MODULE=OFF'
    )
    Invoke-Checked $CmakeExe $opusArgs
    Invoke-Checked $CmakeExe @('--build', $opusBuild, '--parallel', "$Jobs")
    Invoke-Checked $CmakeExe @('--install', $opusBuild)
  } else {
    Write-Host "[$abi] Using cached Opus" -ForegroundColor Green
  }

  # 3c. Google Oboe (static)
  $oboeLibA = Join-Path $depsInstall "lib\$abi\liboboe.a"
  $oboeLibPlain = Join-Path $depsInstall 'lib\liboboe.a'
  if (-not (Test-Path $oboeLibA) -and -not (Test-Path $oboeLibPlain)) {
    Write-Host "[$abi] Building Oboe $OboeVersion..." -ForegroundColor Cyan
    $oboeBuild = Join-Path $abiRoot 'oboe-build'
    $oboeArgs = @(
      '-S', $OboeSrcDir,
      '-B', $oboeBuild
    ) + $commonAndroidArgs + @(
      "-DCMAKE_INSTALL_PREFIX=$depsCmake",
      '-DOBOE_BUILD_SAMPLES=OFF',
      '-DOBOE_BUILD_TESTS=OFF'
    )
    Invoke-Checked $CmakeExe $oboeArgs
    Invoke-Checked $CmakeExe @('--build', $oboeBuild, '--parallel', "$Jobs")
    Invoke-Checked $CmakeExe @('--install', $oboeBuild)
  } else {
    Write-Host "[$abi] Using cached Oboe" -ForegroundColor Green
  }

  # 3d. PJSIP (pjproject 2.18, static, MbedTLS + SRTP + Opus + Oboe + JNI; OpenSL disabled due to double-destroy crash on Android 17)
  if (-not (Test-Path (Join-Path $pjInstall 'lib\cmake\Pj\PjConfig.cmake'))) {
    Write-Host "[$abi] Building pjproject $PjVersion..." -ForegroundColor Cyan
    $pjBuild = Join-Path $abiRoot 'pjproject-build'
    $pjArgs = @(
      '-S', $PjSrcDir,
      '-B', $pjBuild
    ) + $commonAndroidArgs + @(
      "-DCMAKE_INSTALL_PREFIX=$pjInstallCmake",
      "-DCMAKE_PREFIX_PATH=$depsCmake",
      "-DCMAKE_FIND_ROOT_PATH=$depsCmake",
      '-DCMAKE_FIND_ROOT_PATH_MODE_PACKAGE=BOTH',
      '-DCMAKE_FIND_ROOT_PATH_MODE_LIBRARY=BOTH',
      '-DCMAKE_FIND_ROOT_PATH_MODE_INCLUDE=BOTH',
      '-DPJ_WITH_CXX=ON',
      '-DPJ_BUILD_APPS=OFF',
      '-DBUILD_TESTING=OFF',
      '-DPJLIB_WITH_SSL=mbedtls',
      "-DMbedTLS_DIR=$depsCmake/lib/cmake/MbedTLS",
      '-DPJMEDIA_WITH_VIDEO=OFF',
      '-DPJMEDIA_WITH_SRTP=ON',
      '-DPJMEDIA_WITH_OPUS_CODEC=ON',
      "-DOPUS_INCLUDE_DIR=$depsCmake/include",
      "-DOPUS_LIBRARY=$depsCmake/lib/libopus.a",
      '-DPJMEDIA_WITH_AUDIODEV_OBOE=ON',
      "-DOboe_ROOT=$depsCmake",
      '-DPJMEDIA_WITH_AUDIODEV_JNI=ON',
      '-DPJMEDIA_WITH_AUDIODEV_OPENSL=OFF',
      '-DCMAKE_C_FLAGS=-DPJ_JNI_HAS_JNI_ONLOAD=0'
    )
    Invoke-Checked $CmakeExe $pjArgs
    Invoke-Checked $CmakeExe @('--build', $pjBuild, '--parallel', "$Jobs")
    Invoke-Checked $CmakeExe @('--install', $pjBuild)
  } else {
    Write-Host "[$abi] Using cached pjproject" -ForegroundColor Green
  }

  # 3e. materialsip_core (shared .so)
  Write-Host "[$abi] Building libmaterialsip_core.so..." -ForegroundColor Cyan
  $coreBuild = Join-Path $abiRoot 'core-build'
  $coreArgs = @(
    '-S', $CoreSrcDir,
    '-B', $coreBuild,
    '-G', 'Ninja',
    "-DCMAKE_MAKE_PROGRAM=$ninjaCmake",
    "-DCMAKE_TOOLCHAIN_FILE=$ToolchainFile",
    "-DANDROID_ABI=$abi",
    "-DANDROID_PLATFORM=android-$AndroidApi",
    '-DANDROID_STL=c++_static',
    '-DCMAKE_BUILD_TYPE=Release',
    "-DCMAKE_PREFIX_PATH=$pjInstallCmake;$depsCmake",
    "-DCMAKE_FIND_ROOT_PATH=$pjInstallCmake;$depsCmake",
    '-DCMAKE_FIND_ROOT_PATH_MODE_PACKAGE=BOTH',
    '-DCMAKE_FIND_ROOT_PATH_MODE_LIBRARY=BOTH',
    '-DCMAKE_FIND_ROOT_PATH_MODE_INCLUDE=BOTH',
    '-DMATERIALSIPS_BUILD_SMOKE=OFF'
  )
  Invoke-Checked $CmakeExe $coreArgs
  Invoke-Checked $CmakeExe @('--build', $coreBuild, '--parallel', "$Jobs")

  $builtSo = Join-Path $coreBuild 'libmaterialsip_core.so'
  if (-not (Test-Path $builtSo)) {
    throw "Expected $builtSo was not produced."
  }
  $dstSo = Join-Path $outAbiDir 'libmaterialsip_core.so'
  Copy-Item -Force $builtSo $dstSo
  if (Test-Path $LlvmStrip) {
    Invoke-Checked $LlvmStrip @('--strip-unneeded', $dstSo)
  }
  $sizeMb = [Math]::Round((Get-Item $dstSo).Length / 1MB, 2)
  Write-Host "[$abi] Cached stripped libmaterialsip_core.so ($sizeMb MB) -> $dstSo" -ForegroundColor Green

  if (Test-Path $LlvmReadelf) {
    $dynInfo = & $LlvmReadelf -d $dstSo | Select-String 'NEEDED'
    Write-Host "[$abi] ELF NEEDED:" -ForegroundColor DarkGray
    $dynInfo | ForEach-Object { Write-Host "  $_" -ForegroundColor DarkGray }
  }
}

Write-Host "`nAll Android native PJSIP libraries built successfully." -ForegroundColor Green
