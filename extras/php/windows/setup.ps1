<#
.SYNOPSIS
Helper PHP multi-version Windows lewat Scoop bucket versions.

Contoh:
  .\extras\php\windows\setup.ps1 8.2
  .\extras\php\windows\setup.ps1 8.2 8.3
  .\extras\php\windows\setup.ps1 php82 php83

Versi pertama yang disebut menjadi versi aktif.
#>
param(
  [Parameter(ValueFromRemainingArguments = $true)]
  [string[]]$Versions
)

$ErrorActionPreference = 'Stop'

function Fail {
  param([string]$Message)
  [Console]::Error.WriteLine("Error: $Message")
  exit 1
}

function Show-Usage {
  Write-Host "Pemakaian: .\extras\php\windows\setup.ps1 <versi> [versi ...]"
  Write-Host "Contoh: .\extras\php\windows\setup.ps1 8.2 8.3"
  Write-Host "Format: 8.2, 8.2.1, php82"
}

function ConvertTo-PhpPackage {
  param([string]$Value)
  $text = $Value.Trim()
  if ($text -match '^php([0-9]{2,})$') {
    return 'php' + $Matches[1]
  }
  if ($text -match '^([0-9]+)\.([0-9]+)(?:\.[0-9]+)?$') {
    return 'php' + $Matches[1] + $Matches[2]
  }
  if ($text -match '^([0-9]{2,})$') {
    return 'php' + $Matches[1]
  }
  Fail "Versi PHP tidak valid: '$Value'. Contoh: 8.2, 8.3, php82."
}

function Get-ScoopBucketNames {
  $previousErrorAction = $ErrorActionPreference
  $ErrorActionPreference = 'Continue'
  try {
    $output = & scoop bucket list 2>$null
    $code = $LASTEXITCODE
  } finally {
    $ErrorActionPreference = $previousErrorAction
  }
  if ($code -ne 0) {
    Fail "Gagal membaca daftar bucket Scoop."
  }
  $names = @()
  foreach ($line in @($output)) {
    if ([string]$line -match '^\s*([^\s]+)\s+') {
      $names += $Matches[1].ToLowerInvariant()
    }
  }
  return $names
}

function Ensure-ScoopBucket {
  param([string]$Bucket)
  $buckets = Get-ScoopBucketNames
  if ($buckets -contains $Bucket.ToLowerInvariant()) { return }
  Write-Host "Menambah bucket Scoop: $Bucket"
  & scoop bucket add $Bucket
  if ($LASTEXITCODE -ne 0) {
    Fail "Gagal menambah bucket Scoop: $Bucket"
  }
}

function Test-VcRuntimeInstalled {
  $keys = @(
    'HKLM:\SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x64',
    'HKLM:\SOFTWARE\WOW6432Node\Microsoft\VisualStudio\14.0\VC\Runtimes\x64'
  )
  foreach ($key in $keys) {
    if (Test-Path -LiteralPath $key) {
      $props = Get-ItemProperty -LiteralPath $key -ErrorAction SilentlyContinue
      if ($props -and $props.Installed -eq 1) { return $true }
    }
  }
  $previousErrorAction = $ErrorActionPreference
  $ErrorActionPreference = 'Continue'
  try {
    $listed = & scoop list 2>$null
    $code = $LASTEXITCODE
  } finally {
    $ErrorActionPreference = $previousErrorAction
  }
  if ($code -eq 0) {
    foreach ($line in @($listed)) {
      if ([string]$line -match '^\s*vcredist2022\s') { return $true }
    }
  }
  return $false
}

if (-not $Versions) {
  Show-Usage
  exit 1
}

$packages = @()
foreach ($version in $Versions) {
  if ([string]::IsNullOrWhiteSpace($version)) { continue }
  $pkg = ConvertTo-PhpPackage -Value $version
  if ($packages -notcontains $pkg) { $packages += $pkg }
}
if ($packages.Count -eq 0) {
  Show-Usage
  exit 1
}

if (-not (Get-Command scoop -ErrorAction SilentlyContinue)) {
  Fail "Scoop belum terpasang. Jalankan .\install.ps1 base terlebih dahulu."
}

Ensure-ScoopBucket -Bucket 'versions'

if (-not (Test-VcRuntimeInstalled)) {
  Ensure-ScoopBucket -Bucket 'extras'
  Write-Host "Memasang runtime VC++ (extras/vcredist2022)..."
  & scoop install extras/vcredist2022
  if ($LASTEXITCODE -ne 0) {
    Fail "Gagal memasang extras/vcredist2022."
  }
} else {
  Write-Host "Runtime VC++ sudah terpasang."
}

foreach ($pkg in $packages) {
  Write-Host "Memasang versions/$pkg ..."
  & scoop install "versions/$pkg"
  if ($LASTEXITCODE -ne 0) {
    Fail "Gagal memasang versions/$pkg."
  }
}

$active = $packages[0]
Write-Host "Mengaktifkan $active ..."
& scoop reset $active
if ($LASTEXITCODE -ne 0) {
  Fail "Gagal menjalankan scoop reset $active."
}

$scoopRoot = if ($env:SCOOP) { $env:SCOOP } else { Join-Path $env:USERPROFILE 'scoop' }
Write-Host "Versi aktif: $active"
foreach ($pkg in $packages) {
  $iniPath = Join-Path $scoopRoot ("persist\$pkg\cli\php.ini")
  Write-Host ("  {0}: config {1}" -f $pkg, $iniPath)
}
Write-Host "Cek versi: php -v"
foreach ($pkg in ($packages | Select-Object -Skip 1)) {
  Write-Host "Ganti ke ${pkg}: scoop reset $pkg"
}
