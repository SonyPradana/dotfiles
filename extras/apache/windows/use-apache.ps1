param(
  [Parameter(Mandatory = $true)]
  [string]$Version
)
$ErrorActionPreference = "Stop"
$ApacheRoot = Join-Path $env:USERPROFILE ".apache"
$Target = Join-Path $ApacheRoot $Version
$Current = Join-Path $ApacheRoot "apache"
if (-not (Test-Path $Target)) { throw "Apache versi $Version tidak ditemukan di $Target" }
$Existing = Get-Item -LiteralPath $Current -Force -ErrorAction SilentlyContinue
if ($Existing) {
  if ($Existing.LinkType -in @("Junction", "SymbolicLink")) { cmd /c rmdir "$Current" }
  else { throw "Target $Current ada dan bukan link." }
}
New-Item -ItemType Junction -Path $Current -Target $Target | Out-Null
Write-Host "Apache aktif: $Version"
