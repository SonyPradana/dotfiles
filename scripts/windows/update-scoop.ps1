# Update Scoop itself and all installed Scoop apps.
$ErrorActionPreference = 'Stop'

function Fail {
  param([string]$Message)
  [Console]::Error.WriteLine("Error: $Message")
  exit 1
}

if (-not (Get-Command scoop -ErrorAction SilentlyContinue)) {
  Fail "Scoop belum terpasang. Jalankan .\install.ps1 base terlebih dahulu."
}

Write-Host "Update Scoop..."
& scoop update
if ($LASTEXITCODE -ne 0) {
  Fail "scoop update gagal."
}

Write-Host "Update semua aplikasi Scoop..."
& scoop update '*'
if ($LASTEXITCODE -ne 0) {
  Fail "scoop update '*' gagal."
}

Write-Host "Scoop dan aplikasi selesai di-update."
