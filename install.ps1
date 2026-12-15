param(
  [switch]$Full,
  [Parameter(Position = 0, ValueFromRemainingArguments = $true)]
  [string[]]$Components
)
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$BackupDir = Join-Path $env:USERPROFILE (".dotfiles-backup\" + (Get-Date -Format "yyyyMMdd-HHmmss"))
$Keys = @("base", "wezterm", "nvim", "opencode", "scripts", "env", "vscode", "php", "apache", "mariadb")
$Labels = @(
  "Config dasar (git, starship, lazygit, PowerShell profile, Windows Terminal)",
  "WezTerm + font Nerd Font",
  "Neovim (LazyVim)",
  "OpenCode",
  "Helper scripts",
  "Env SOPS + age",
  "Extras VSCode",
  "Extras PHP",
  "Extras Apache",
  "Extras MariaDB"
)

function Test-Component([string]$Name) { return $Keys -contains $Name }

function Show-Menu {
  $Selected = @{}
  foreach ($Key in $Keys) { $Selected[$Key] = $false }
  $Idx = 0
  while ($true) {
    Clear-Host
    Write-Host "Pilih komponen (panah atas/bawah, Space, a semua, Enter pasang, q batal)"
    Write-Host ""
    for ($I = 0; $I -lt $Keys.Count; $I++) {
      $Mark = if ($Selected[$Keys[$I]]) { "[x]" } else { "[ ]" }
      $Pointer = if ($I -eq $Idx) { ">" } else { " " }
      Write-Host "$Pointer $Mark $($Labels[$I])"
    }
    $KeyInfo = [Console]::ReadKey($true)
    if ($KeyInfo.Key -eq [ConsoleKey]::UpArrow) { $Idx = ($Idx - 1 + $Keys.Count) % $Keys.Count }
    elseif ($KeyInfo.Key -eq [ConsoleKey]::DownArrow) { $Idx = ($Idx + 1) % $Keys.Count }
    elseif ($KeyInfo.Key -eq [ConsoleKey]::Spacebar) { $Selected[$Keys[$Idx]] = -not $Selected[$Keys[$Idx]] }
    elseif ($KeyInfo.Key -eq [ConsoleKey]::Enter) { return $Selected }
    elseif ($KeyInfo.Key -eq [ConsoleKey]::Q) { Write-Host "Dibatalkan."; exit 0 }
    elseif ($KeyInfo.Key -eq [ConsoleKey]::A) {
      $All = $true
      foreach ($K in $Keys) { if (-not $Selected[$K]) { $All = $false } }
      foreach ($K in $Keys) { $Selected[$K] = -not $All }
    }
  }
}

function Backup-Target([string]$Target) {
  $Rel = $Target
  $HomePrefix = $env:USERPROFILE.TrimEnd("\") + "\"
  if ($Rel.ToLower().StartsWith($HomePrefix.ToLower())) { $Rel = $Rel.Substring($HomePrefix.Length) }
  $Backup = Join-Path $BackupDir $Rel
  New-Item -ItemType Directory -Force -Path (Split-Path -Parent $Backup) | Out-Null
  Move-Item -LiteralPath $Target -Destination $Backup -Force
}

function Deploy-Item {
  param([string]$Source, [string]$Target, [switch]$Directory)
  $Resolved = (Resolve-Path -LiteralPath $Source).Path
  $Existing = Get-Item -LiteralPath $Target -Force -ErrorAction SilentlyContinue
  if ($Existing) {
    if ($Existing.LinkType -in @("Junction", "SymbolicLink")) {
      $ExistingTarget = @($Existing.Target)[0]
      if ($ExistingTarget -and ($ExistingTarget -eq $Resolved)) { return }
    }
    Backup-Target $Target
  }
  New-Item -ItemType Directory -Force -Path (Split-Path -Parent $Target) | Out-Null
  if ($Directory) {
    New-Item -ItemType Junction -Path $Target -Target $Resolved | Out-Null
  } else {
    try { New-Item -ItemType HardLink -Path $Target -Target $Resolved -ErrorAction Stop | Out-Null }
    catch { Copy-Item -Force -LiteralPath $Resolved -Destination $Target }
  }
}

function Deploy-Copy {
  param([string]$Source, [string]$Target)
  $Resolved = (Resolve-Path -LiteralPath $Source).Path
  $Existing = Get-Item -LiteralPath $Target -Force -ErrorAction SilentlyContinue
  if ($Existing) {
    if ((Test-Path -LiteralPath $Target -PathType Leaf) -and ((Get-FileHash -Algorithm SHA256 -Path $Resolved).Hash -eq (Get-FileHash -Algorithm SHA256 -Path $Target).Hash)) { return }
    Backup-Target $Target
  }
  New-Item -ItemType Directory -Force -Path (Split-Path -Parent $Target) | Out-Null
  Copy-Item -Force -LiteralPath $Resolved -Destination $Target
}

function Ensure-Scoop {
  if (-not (Get-Command scoop -ErrorAction SilentlyContinue)) {
    Write-Host "Menginstall Scoop..."
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Invoke-Expression (Invoke-RestMethod -Uri "https://get.scoop.sh")
    $env:Path = "$env:USERPROFILE\scoop\shims;$env:USERPROFILE\scoop\apps\scoop\current\bin;$env:Path"
  }
}

$Chosen = @()
$Help = $false
foreach ($Arg in @($Components)) {
  if (-not $Arg) { continue }
  if ($Arg -in @("-h", "--help", "/?")) { $Help = $true; continue }
  if (-not (Test-Component $Arg)) { Write-Error "Komponen tidak dikenal: $Arg"; exit 1 }
  $Chosen += $Arg
}
if ($Help) {
  Write-Host "Pemakaian: .\install.ps1 [komponen...] [-Full]"
  Write-Host "Komponen: $($Keys -join ' ')"
  exit 0
}
if ($Full) { $Chosen = $Keys }
elseif ($Chosen.Count -eq 0) {
  if (-not [Environment]::UserInteractive) {
    Write-Error "stdin bukan terminal interaktif. Berikan komponen atau -Full."
    exit 1
  }
  $MenuResult = Show-Menu
  foreach ($K in $Keys) { if ($MenuResult[$K]) { $Chosen += $K } }
}
$Chosen = @($Chosen | Select-Object -Unique)
if ($Chosen.Count -eq 0) { Write-Host "Tidak ada komponen dipilih."; exit 0 }

$Manifest = Get-Content (Join-Path $Root "windows\scoop.json") -Raw | ConvertFrom-Json
$Packages = @()
foreach ($K in $Chosen) {
  $Prop = $Manifest.packages.PSObject.Properties[$K]
  if ($Prop) { $Packages += @($Prop.Value) }
}
$Packages = @($Packages | Where-Object { $_ } | Select-Object -Unique)
if ($Packages.Count -gt 0) {
  $InstallPackages = $false
  if ($Full) { $InstallPackages = $true }
  elseif ([Environment]::UserInteractive) {
    $Answer = Read-Host "Install paket via scoop: $($Packages -join ' ')? (y/N)"
    if ($Answer -match '^[Yy]$') { $InstallPackages = $true }
  }
  if ($InstallPackages) {
    Ensure-Scoop
    foreach ($Bucket in $Manifest.buckets) {
      if ($Bucket -ne "main") { & scoop bucket add $Bucket 2>$null | Out-Null }
    }
    foreach ($Pkg in $Packages) {
      Write-Host "Install $Pkg..."
      & scoop install $Pkg
      if ($LASTEXITCODE -ne 0) { Write-Warning "Gagal install $Pkg" }
    }
  }
}

foreach ($K in $Chosen) {
  switch ($K) {
    "base" {
      Deploy-Item (Join-Path $Root "config\git\config") (Join-Path $env:USERPROFILE ".gitconfig")
      Deploy-Item (Join-Path $Root "config\starship.toml") (Join-Path $env:USERPROFILE ".config\starship.toml")
      Deploy-Item (Join-Path $Root "config\lazygit\config.yml") (Join-Path $env:USERPROFILE ".config\lazygit\config.yml")
      Deploy-Item (Join-Path $Root "windows\powershell\profile.ps1") $PROFILE
      $TerminalState = Join-Path $env:LOCALAPPDATA "Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState"
      if (Test-Path $TerminalState) {
        Deploy-Copy (Join-Path $Root "windows\terminal\settings.json") (Join-Path $TerminalState "settings.json")
      } else {
        Write-Host "Windows Terminal tidak terdeteksi; settings dilewati."
      }
    }
    "wezterm" {
      Deploy-Item (Join-Path $Root "config\wezterm") (Join-Path $env:USERPROFILE ".config\wezterm") -Directory
      & (Join-Path $Root "fonts\install.ps1")
    }
    "nvim" {
      Deploy-Item (Join-Path $Root "config\nvim") (Join-Path $env:LOCALAPPDATA "nvim") -Directory
    }
    "opencode" {
      Deploy-Item (Join-Path $Root "config\opencode") (Join-Path $env:USERPROFILE ".config\opencode") -Directory
    }
    "scripts" {
      $BinDir = Join-Path $env:USERPROFILE "bin"
      Deploy-Item (Join-Path $Root "scripts\windows\update-scoop.ps1") (Join-Path $BinDir "update-scoop.ps1")
      Write-Host "Helper Windows: $BinDir\update-scoop.ps1"
    }
    "env" {
      New-Item -ItemType Directory -Force -Path (Join-Path $env:USERPROFILE ".config\sops\age") | Out-Null
      $BinDir = Join-Path $env:USERPROFILE "bin"
      Deploy-Item (Join-Path $Root "env\load.ps1") (Join-Path $BinDir "dotfiles-env.ps1")
      Write-Host "Isi env/.sops.yaml dengan public key age, lalu dot-source dotfiles-env.ps1."
    }
    "vscode" {
      Deploy-Copy (Join-Path $Root "extras\vscode\settings.default.json") (Join-Path $env:APPDATA "Code\User\settings.json")
    }
    "php" {
      Deploy-Item (Join-Path $Root "extras\php\config\php.ini") (Join-Path $env:USERPROFILE ".php\config\php.ini")
    }
    "apache" {
      Deploy-Item (Join-Path $Root "extras\apache\config\httpd.conf") (Join-Path $env:USERPROFILE ".apache\config\httpd.conf")
    }
    "mariadb" {
      Deploy-Item (Join-Path $Root "extras\mariadb\config\my.ini") (Join-Path $env:USERPROFILE ".mariadb\config\my.ini")
      New-Item -ItemType Directory -Force -Path (Join-Path $env:USERPROFILE ".mariadb\data") | Out-Null
    }
  }
}
if (Test-Path $BackupDir) { Write-Host "Backup config lama: $BackupDir" }
Write-Host "Selesai: $($Chosen -join ' ')"
