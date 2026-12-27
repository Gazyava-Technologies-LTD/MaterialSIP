<#
.SYNOPSIS
Compiles the Windows x64 Inno Setup installer (dist\MaterialSIP-Setup-Windows-x64.exe)
from build\windows\x64\runner\Release\ and generates a SHA-256 checksum.
#>
param(
  [switch]$BuildFlutter
)

$ErrorActionPreference = 'Stop'
$RepoRoot = Split-Path -Parent $PSScriptRoot
$IssPath = Join-Path $RepoRoot 'windows\installer\materialsip.iss'
$ReleaseDir = Join-Path $RepoRoot 'build\windows\x64\runner\Release'
$DistDir = Join-Path $RepoRoot 'dist'

$pubspec = Get-Content -Path (Join-Path $RepoRoot 'pubspec.yaml') -Raw
if ($pubspec -match '(?m)^version:\s*([^\s#]+)') {
  $appVer = $Matches[1].Split('+')[0]
} else {
  $appVer = '1.0.0'
}

if ($BuildFlutter -or -not (Test-Path (Join-Path $ReleaseDir 'materialsip.exe'))) {
  Push-Location $RepoRoot
  try {
    $env:CL = '/MP'
    $env:CMAKE_BUILD_PARALLEL_LEVEL = "$env:NUMBER_OF_PROCESSORS"
    flutter build windows --release
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
  } finally {
    Pop-Location
  }
}

$isccCandidates = @(
  (Get-Command iscc -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source),
  "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe",
  'C:\Program Files (x86)\Inno Setup 6\ISCC.exe',
  'C:\Program Files\Inno Setup 6\ISCC.exe',
  'D:\Progs\Inno Setup 6\ISCC.exe'
) | Where-Object { $_ -and (Test-Path $_) }

$iscc = $isccCandidates | Select-Object -First 1
if (-not $iscc) {
  throw 'Inno Setup 6 (ISCC.exe) not found. Install Inno Setup 6 and retry.'
}

New-Item -ItemType Directory -Force -Path $DistDir | Out-Null

Write-Host "Compiling installer with: $iscc (version $appVer)" -ForegroundColor Cyan
& $iscc "/DMyAppVersion=$appVer" $IssPath
if ($LASTEXITCODE -ne 0) {
  throw "ISCC failed with exit code $LASTEXITCODE"
}

$outExe = Join-Path $DistDir 'MaterialSIP-Setup-Windows-x64.exe'
if (-not (Test-Path $outExe)) {
  throw "Expected installer not found: $outExe"
}

$hash = (Get-FileHash -Algorithm SHA256 $outExe).Hash.ToLowerInvariant()
Set-Content -Path "$outExe.sha256" -Value "$hash  MaterialSIP-Setup-Windows-x64.exe" -Encoding ASCII
$mb = [Math]::Round((Get-Item $outExe).Length / 1MB, 2)
Write-Host "Built installer: $outExe ($mb MB)" -ForegroundColor Green
Write-Host "Checksum written: $outExe.sha256" -ForegroundColor Green
