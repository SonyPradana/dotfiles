param(
  [Parameter(Mandatory = $true)]
  [string]$Version
)
$ErrorActionPreference = "Stop"
$MariaRoot = Join-Path $env:USERPROFILE ".mariadb"
$Target = Join-Path $MariaRoot $Version
$Current = Join-Path $MariaRoot "mariadb"
if (-not (Test-Path $Target)) { throw "MariaDB versi $Version tidak ditemukan di $Target" }
$Existing = Get-Item -LiteralPath $Current -Force -ErrorAction SilentlyContinue
if ($Existing) {
  if ($Existing.LinkType -in @("Junction", "SymbolicLink")) { cmd /c rmdir "$Current" }
  else { throw "Target $Current ada dan bukan link." }
}
New-Item -ItemType Junction -Path $Current -Target $Target | Out-Null
Write-Host "MariaDB aktif: $Version"
