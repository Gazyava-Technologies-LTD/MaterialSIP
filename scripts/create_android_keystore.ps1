<#
.SYNOPSIS
Generates a local Android release keystore (PKCS12/JKS) and android/key.properties
outside of Git version control.
#>
param(
  [string]$KeystorePath = 'android\keystore\release.jks',
  [string]$Alias = 'materialsip',
  [string]$Password = '',
  [string]$DName = 'CN=MaterialSIP, OU=Desktop-Mobile, O=Cybertveu, C=LV',
  [int]$ValidityDays = 10000,
  [switch]$Force
)

$ErrorActionPreference = 'Stop'
$RepoRoot = Split-Path -Parent $PSScriptRoot
$AbsKeystore = if ([System.IO.Path]::IsPathRooted($KeystorePath)) {
  $KeystorePath
} else {
  Join-Path $RepoRoot $KeystorePath
}

if ((Test-Path $AbsKeystore) -and -not $Force) {
  throw "Keystore already exists at $AbsKeystore. Pass -Force to overwrite."
}

if ([string]::IsNullOrEmpty($Password)) {
  if ($env:MATERIALSIP_KEYSTORE_PASSWORD) {
    $Password = $env:MATERIALSIP_KEYSTORE_PASSWORD
  } else {
    $sec = Read-Host -Prompt 'Enter keystore & key password (min 6 chars)' -AsSecureString
    $bstr = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)
    try {
      $Password = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($bstr)
    } finally {
      [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
    }
  }
}

if ($Password.Length -lt 6) {
  throw 'Keystore password must be at least 6 characters long.'
}

# Locate keytool from PATH or active java.home
$keytoolCmd = Get-Command keytool -ErrorAction SilentlyContinue
if ($keytoolCmd) {
  $keytool = $keytoolCmd.Source
} else {
  $prevEap = $ErrorActionPreference
  $ErrorActionPreference = 'Continue'
  $javaProps = & java -XshowSettings:properties -version 2>&1
  $ErrorActionPreference = $prevEap
  $jhomeLine = $javaProps | Select-String 'java\.home\s*=' | Select-Object -First 1
  if (-not $jhomeLine) {
    throw 'Could not locate keytool or JDK. Install JDK 17/21 and add it to PATH.'
  }
  $jhome = $jhomeLine.ToString().Split('=', 2)[1].Trim()
  $keytool = Join-Path $jhome 'bin\keytool.exe'
  if (-not (Test-Path $keytool)) {
    throw "keytool.exe not found at $keytool"
  }
}

$ksDir = Split-Path -Parent $AbsKeystore
New-Item -ItemType Directory -Force -Path $ksDir | Out-Null
if (Test-Path $AbsKeystore) {
  Remove-Item -Force $AbsKeystore
}

$prevEap = $ErrorActionPreference
$ErrorActionPreference = 'Continue'
& $keytool -genkeypair `
  -keystore $AbsKeystore `
  -storetype PKCS12 `
  -keyalg RSA `
  -keysize 4096 `
  -sigalg SHA256withRSA `
  -validity $ValidityDays `
  -alias $Alias `
  -storepass $Password `
  -keypass $Password `
  -dname $DName 2>&1 | Out-Host
$ktExit = $LASTEXITCODE
$ErrorActionPreference = $prevEap

if ($ktExit -ne 0) {
  throw "keytool failed with exit code $ktExit"
}

$androidDir = Join-Path $RepoRoot 'android'
$relStoreFile = $AbsKeystore
if ($AbsKeystore.StartsWith($androidDir, [System.StringComparison]::OrdinalIgnoreCase)) {
  $relStoreFile = $AbsKeystore.Substring($androidDir.Length + 1).Replace('\', '/')
} else {
  $relStoreFile = $AbsKeystore.Replace('\', '/')
}

$keyPropsPath = Join-Path $androidDir 'key.properties'
$propsContent = @(
  "storeFile=$relStoreFile"
  "storePassword=$Password"
  "keyAlias=$Alias"
  "keyPassword=$Password"
) -join "`n"
[System.IO.File]::WriteAllText(
  $keyPropsPath,
  $propsContent + "`n",
  (New-Object System.Text.UTF8Encoding($false))
)

Write-Host "Created local Android release keystore: $AbsKeystore" -ForegroundColor Green
Write-Host "Wrote local signing config (Git-ignored): $keyPropsPath" -ForegroundColor Green
