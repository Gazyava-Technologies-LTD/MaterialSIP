<#
.SYNOPSIS
Builds signed Android release APKs split per ABI (armeabi-v7a, arm64-v8a, x86_64)
and copies versioned artifacts + SHA-256 checksums into dist/.
#>
param(
  [switch]$Universal,
  [switch]$AppBundle,
  [string]$OutputDir = ''
)

$ErrorActionPreference = 'Stop'
$RepoRoot = Split-Path -Parent $PSScriptRoot
if ([string]::IsNullOrEmpty($OutputDir)) {
  $OutputDir = Join-Path $RepoRoot 'dist'
}

$pubspec = Get-Content -Path (Join-Path $RepoRoot 'pubspec.yaml') -Raw
if ($pubspec -match '(?m)^version:\s*([^\s#]+)') {
  $appVer = $Matches[1].Split('+')[0]
} else {
  $appVer = '1.0.0'
}

Push-Location $RepoRoot
try {
  New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null

  if ($AppBundle) {
    Write-Host 'Building signed Android App Bundle (.aab)...' -ForegroundColor Cyan
    flutter build appbundle --release -t lib/main.dart --obfuscate --split-debug-info=build/app/outputs/symbols
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    $srcAab = Join-Path $RepoRoot 'build\app\outputs\bundle\release\app-release.aab'
    $dstAab = Join-Path $OutputDir "materialsip-$appVer-android.aab"
    Copy-Item -Force $srcAab $dstAab
    $hash = (Get-FileHash -Algorithm SHA256 $dstAab).Hash.ToLowerInvariant()
    Set-Content -Path "$dstAab.sha256" -Value "$hash  $(Split-Path -Leaf $dstAab)" -Encoding ASCII
    Write-Host "Built AAB -> $dstAab" -ForegroundColor Green
    return
  }

  if ($Universal) {
    Write-Host 'Building universal signed Android APK...' -ForegroundColor Cyan
    flutter build apk --release -t lib/main.dart --obfuscate --split-debug-info=build/app/outputs/symbols
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    $srcApk = Join-Path $RepoRoot 'build\app\outputs\flutter-apk\app-release.apk'
    $dstApk = Join-Path $OutputDir "materialsip-$appVer-android-universal.apk"
    Copy-Item -Force $srcApk $dstApk
    $hash = (Get-FileHash -Algorithm SHA256 $dstApk).Hash.ToLowerInvariant()
    Set-Content -Path "$dstApk.sha256" -Value "$hash  $(Split-Path -Leaf $dstApk)" -Encoding ASCII
    Write-Host "Built universal APK -> $dstApk" -ForegroundColor Green
    return
  }

  Write-Host 'Building signed Android APKs with ABI split (arm64-v8a, armeabi-v7a, x86_64)...' -ForegroundColor Cyan
  flutter build apk --release --split-per-abi -t lib/main.dart --obfuscate --split-debug-info=build/app/outputs/symbols
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

  $apkDir = Join-Path $RepoRoot 'build\app\outputs\flutter-apk'
  $abis = @('arm64-v8a', 'armeabi-v7a', 'x86_64')
  $checksumLines = @()
  foreach ($abi in $abis) {
    $src = Join-Path $apkDir "app-$abi-release.apk"
    if (Test-Path $src) {
      $dstName = "materialsip-$appVer-android-$abi.apk"
      $dst = Join-Path $OutputDir $dstName
      Copy-Item -Force $src $dst
      $hash = (Get-FileHash -Algorithm SHA256 $dst).Hash.ToLowerInvariant()
      $checksumLines += "$hash  $dstName"
      Write-Host "Built split APK ($abi) -> $dst" -ForegroundColor Green
    }
  }
  if ($checksumLines.Count -gt 0) {
    $sumFile = Join-Path $OutputDir "materialsip-$appVer-android-apks.sha256"
    Set-Content -Path $sumFile -Value ($checksumLines -join "`n") -Encoding ASCII
    Write-Host "Checksums -> $sumFile" -ForegroundColor Green
  }
} finally {
  Pop-Location
}
