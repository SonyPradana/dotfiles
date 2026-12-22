# Extras toolchain cadangan: Rust + MinGW lewat Scoop.
# Tidak pernah dipanggil otomatis oleh install.ps1/deploy.ps1.
$ErrorActionPreference = 'Stop'

function Fail {
  param([string]$Message)
  [Console]::Error.WriteLine("Error: $Message")
  exit 1
}

function Show-ToolVersion {
  param([string]$Tool)
  $command = Get-Command $Tool -ErrorAction SilentlyContinue
  if (-not $command) {
    Write-Warning "$Tool belum ditemukan di PATH sesi ini. Buka terminal baru atau cek PATH Scoop."
    return
  }
  $version = ''
  try {
    $previousErrorAction = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
      $version = (& $Tool --version 2>$null | Select-Object -First 1)
    } finally {
      $ErrorActionPreference = $previousErrorAction
    }
  } catch {
  }
  if ($version) {
    Write-Host "$Tool`: $version ($($command.Source))"
  } else {
    Write-Host "$Tool`: $($command.Source)"
  }
}

$hasRustc = [bool](Get-Command rustc -ErrorAction SilentlyContinue)
$hasCargo = [bool](Get-Command cargo -ErrorAction SilentlyContinue)
$hasGcc = [bool](Get-Command gcc -ErrorAction SilentlyContinue)
$needRust = -not ($hasRustc -and $hasCargo)
$needMingw = -not $hasGcc

if (-not $needRust -and -not $needMingw) {
  Write-Host "Rust dan C compiler sudah ada."
  Show-ToolVersion -Tool 'rustc'
  Show-ToolVersion -Tool 'cargo'
  Show-ToolVersion -Tool 'gcc'
  Write-Host "Toolchain selesai. Default tetap pakai parser Tree-sitter prebuilt."
  exit 0
}

if (-not (Get-Command scoop -ErrorAction SilentlyContinue)) {
  Fail "Scoop belum terpasang. Jalankan .\install.ps1 base terlebih dahulu."
}

if ($needRust) {
  Write-Host "Memasang rustup-gnu lewat Scoop..."
  & scoop install rustup-gnu
  if ($LASTEXITCODE -ne 0) { Fail "Gagal memasang rustup-gnu lewat Scoop." }
} else {
  Write-Host "Rust sudah ada."
}

if ($needMingw) {
  Write-Host "Memasang mingw lewat Scoop..."
  & scoop install mingw
  if ($LASTEXITCODE -ne 0) { Fail "Gagal memasang mingw lewat Scoop." }
} else {
  Write-Host "C compiler sudah ada."
}

$scoopRoot = if ($env:SCOOP) { $env:SCOOP } else { Join-Path $env:USERPROFILE 'scoop' }
$scoopShims = Join-Path $scoopRoot 'shims'
$machinePath = [Environment]::GetEnvironmentVariable('Path', 'Machine')
$userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
$seen = @{}
$pathParts = @()
foreach ($scopePath in @($scoopShims, $machinePath, $userPath, $env:Path)) {
  if (-not $scopePath) { continue }
  foreach ($part in @($scopePath -split ';')) {
    if ([string]::IsNullOrWhiteSpace($part)) { continue }
    $trimmed = $part.Trim()
    $key = $trimmed.TrimEnd('\').ToLowerInvariant()
    if (-not $seen.ContainsKey($key)) {
      $seen[$key] = $true
      $pathParts += $trimmed
    }
  }
}
$env:Path = $pathParts -join ';'

Write-Host "Toolchain selesai:"
Show-ToolVersion -Tool 'rustc'
Show-ToolVersion -Tool 'cargo'
Show-ToolVersion -Tool 'gcc'
Write-Host "Default tetap pakai parser Tree-sitter prebuilt."
