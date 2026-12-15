param(
  [Parameter(Mandatory = $true)]
  [string]$Version
)
$ErrorActionPreference = "Stop"
$PhpRoot = Join-Path $env:USERPROFILE ".php"
$Target = Join-Path $PhpRoot $Version
$Current = Join-Path $PhpRoot "php"
if (-not (Test-Path $Target)) { throw "PHP versi $Version tidak ditemukan di $Target" }
$Existing = Get-Item -LiteralPath $Current -Force -ErrorAction SilentlyContinue
if ($Existing) {
  if ($Existing.LinkType -in @("Junction", "SymbolicLink")) { cmd /c rmdir "$Current" }
  else { throw "Target $Current ada dan bukan link." }
}
New-Item -ItemType Junction -Path $Current -Target $Target | Out-Null
$ConfigFile = Join-Path $PhpRoot "config\php.ini"
if ((Test-Path $ConfigFile) -and -not (Test-Path (Join-Path $Target "php.ini"))) {
  Copy-Item -Force $ConfigFile (Join-Path $Target "php.ini")
}
Write-Host "PHP aktif: $Version. Tambahkan $PhpRoot\php ke PATH bila belum."
