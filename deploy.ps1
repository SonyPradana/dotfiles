<#
.SYNOPSIS
Windows config deploy/update for the dotfiles.

Hanya pasang/update config, backup, junction/hardlink, dan PATH.
Tidak memasang paket Scoop; untuk paket gunakan install.ps1.
#>
param(
  [switch]$Full,
  [switch]$LazyVim,
  [Alias('h')]
  [switch]$Help,
  [Parameter(Position = 0, ValueFromRemainingArguments = $true)]
  [string[]]$Components
)

$ErrorActionPreference = 'Stop'

function Fail {
  param([string]$Message)
  [Console]::Error.WriteLine("Error: $Message")
  exit 1
}

function Show-Usage {
  Write-Host @"
Pemakaian: .\deploy.ps1 [komponen...] [-Full] [-LazyVim]
Komponen deploy: base nvim opencode scripts env wezterm vscode
  base     PowerShell profile, Windows Terminal settings, Starship config
  nvim     config/nvim -> %LOCALAPPDATA%\nvim
  opencode config/opencode/opencode.jsonc saja
  scripts  helper scripts -> %USERPROFILE%\bin
  env      loader env -> %USERPROFILE%\bin + %APPDATA%\sops\age
  wezterm  config/wezterm -> %USERPROFILE%\.config\wezterm
  vscode   extras/vscode/settings.json -> %APPDATA%\Code\User\settings.json
-Full     pilih semua komponen deploy
-LazyVim  backup lalu copy config/nvim ke %LOCALAPPDATA%\nvim (bukan junction)
Backup target lama: %USERPROFILE%\.dotfiles-backup\<timestamp>\
Script ini hanya memasang/update config. Untuk memasang paket, jalankan .\install.ps1.
"@
}

function Test-InteractiveInput {
  try {
    return -not [Console]::IsInputRedirected
  } catch {
    return [Environment]::UserInteractive
  }
}

$root = $PSScriptRoot
$homeDir = $env:USERPROFILE
if (-not $homeDir) { $homeDir = [Environment]::GetFolderPath('UserProfile') }
if (-not $homeDir) { Fail "Tidak bisa menentukan folder home user." }

$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$backupRoot = Join-Path $homeDir '.dotfiles-backup'
$backupDir = Join-Path $backupRoot $stamp
$suffix = 1
while (Test-Path -LiteralPath $backupDir) {
  $backupDir = Join-Path $backupRoot ("{0}-{1}" -f $stamp, $suffix)
  $suffix++
}

function Get-BackupDestination {
  param([string]$Target)
  $full = [IO.Path]::GetFullPath($Target)
  $homePrefix = [IO.Path]::GetFullPath($homeDir).TrimEnd('\') + '\'
  if ($full.StartsWith($homePrefix, [StringComparison]::OrdinalIgnoreCase)) {
    $relative = $full.Substring($homePrefix.Length)
  } else {
    $relative = Join-Path '_external' ($full -replace ':', '')
  }
  $destination = Join-Path $backupDir $relative
  $parent = Split-Path -Parent $destination
  if ($parent) { New-Item -ItemType Directory -Force -Path $parent | Out-Null }
  return $destination
}

function Test-TargetExists {
  param([string]$Path)
  $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
  return ($null -ne $item)
}

function Move-ToBackup {
  param([string]$Target)
  $item = Get-Item -LiteralPath $Target -Force -ErrorAction SilentlyContinue
  if (-not $item) { return }
  $destination = Get-BackupDestination -Target $Target
  if ($item.PSIsContainer) {
    [IO.Directory]::Move([IO.Path]::GetFullPath($Target), [IO.Path]::GetFullPath($destination))
  } else {
    [IO.File]::Move([IO.Path]::GetFullPath($Target), [IO.Path]::GetFullPath($destination))
  }
  Write-Host "Backup: $Target -> $destination"
}

function Test-SameJunction {
  param([string]$Path, [string]$Expected)
  $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
  if (-not $item) { return $false }
  if (-not ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { return $false }
  $targets = @($item.Target)
  if ($targets.Count -eq 0 -or -not $targets[0]) { return $false }
  try {
    $actual = [IO.Path]::GetFullPath([string]$targets[0]).TrimEnd('\')
    $wanted = [IO.Path]::GetFullPath($Expected).TrimEnd('\')
  } catch {
    return $false
  }
  return [string]::Equals($actual, $wanted, [StringComparison]::OrdinalIgnoreCase)
}

function Test-SameFileContent {
  param([string]$Source, [string]$Target)
  if (-not (Test-Path -LiteralPath $Source -PathType Leaf)) { return $false }
  $targetItem = Get-Item -LiteralPath $Target -Force -ErrorAction SilentlyContinue
  if (-not $targetItem -or $targetItem.PSIsContainer) { return $false }
  if (-not (Test-Path -LiteralPath $Target -PathType Leaf)) { return $false }
  $sourceItem = Get-Item -LiteralPath $Source
  if ($sourceItem.Length -ne $targetItem.Length) { return $false }
  $sourceHash = (Get-FileHash -LiteralPath $Source -Algorithm SHA256).Hash
  $targetHash = (Get-FileHash -LiteralPath $Target -Algorithm SHA256).Hash
  return [string]::Equals($sourceHash, $targetHash, [StringComparison]::OrdinalIgnoreCase)
}

function Deploy-Junction {
  param([string]$Source, [string]$Target)
  if (-not (Test-Path -LiteralPath $Source -PathType Container)) {
    Fail "Sumber direktori tidak ditemukan: $Source"
  }
  if (Test-SameJunction -Path $Target -Expected $Source) {
    Write-Host "Sudah junction: $Target"
    return
  }
  if (Test-TargetExists -Path $Target) {
    Move-ToBackup -Target $Target
  }
  $parent = Split-Path -Parent $Target
  if ($parent) { New-Item -ItemType Directory -Force -Path $parent | Out-Null }
  New-Item -ItemType Junction -Path $Target -Target $Source | Out-Null
  Write-Host "Junction: $Target -> $Source"
}

function Deploy-File {
  param([string]$Source, [string]$Target)
  if (-not (Test-Path -LiteralPath $Source -PathType Leaf)) {
    Fail "Sumber file tidak ditemukan: $Source"
  }
  if (Test-SameFileContent -Source $Source -Target $Target) {
    Write-Host "Sudah sama: $Target"
    return
  }
  if (Test-TargetExists -Path $Target) {
    Move-ToBackup -Target $Target
  }
  $parent = Split-Path -Parent $Target
  if ($parent) { New-Item -ItemType Directory -Force -Path $parent | Out-Null }
  try {
    New-Item -ItemType HardLink -Path $Target -Target $Source -ErrorAction Stop | Out-Null
    Write-Host "Hardlink: $Target -> $Source"
  } catch {
    Copy-Item -LiteralPath $Source -Destination $Target -Force
    Write-Host "Copy: $Target (hardlink tidak tersedia: $($_.Exception.Message))"
  }
}

function Deploy-CopyDir {
  param([string]$Source, [string]$Target)
  if (-not (Test-Path -LiteralPath $Source -PathType Container)) {
    Fail "Sumber direktori tidak ditemukan: $Source"
  }
  if (Test-TargetExists -Path $Target) {
    Move-ToBackup -Target $Target
  }
  New-Item -ItemType Directory -Force -Path $Target | Out-Null
  foreach ($child in Get-ChildItem -LiteralPath $Source -Force) {
    Copy-Item -LiteralPath $child.FullName -Destination $Target -Recurse -Force
  }
  Write-Host "Copy: $Target"
}

function Ensure-BinPath {
  $bin = Join-Path $homeDir 'bin'
  New-Item -ItemType Directory -Force -Path $bin | Out-Null
  $normalized = $bin.TrimEnd('\')
  $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
  if ($null -eq $userPath) { $userPath = '' }
  $parts = @($userPath -split ';' | Where-Object { $_.Trim() -ne '' })
  $present = $false
  foreach ($part in $parts) {
    if ($part.Trim().TrimEnd('\') -ieq $normalized) { $present = $true; break }
  }
  if (-not $present) {
    $newPath = if ($userPath.Trim() -eq '') { $bin } else { $userPath.TrimEnd(';') + ';' + $bin }
    [Environment]::SetEnvironmentVariable('Path', $newPath, 'User')
    Write-Host "Menambahkan ke User PATH: $bin"
  }
  $processParts = @($env:Path -split ';' | Where-Object { $_.Trim() -ne '' })
  $inProcess = $false
  foreach ($part in $processParts) {
    if ($part.Trim().TrimEnd('\') -ieq $normalized) { $inProcess = $true; break }
  }
  if (-not $inProcess) { $env:Path = "$bin;$env:Path" }
}

function Assert-ValidJson {
  param([string]$Path)
  try {
    $null = Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json
  } catch {
    Fail "JSON tidak valid: $Path ($($_.Exception.Message))"
  }
}

$keys = @('base', 'nvim', 'opencode', 'scripts', 'env', 'wezterm', 'vscode')
$order = @('base', 'lazyvim', 'nvim', 'opencode', 'scripts', 'env', 'wezterm', 'vscode')
$labels = @(
  'Base config (PowerShell profile, Windows Terminal, Starship)',
  'Neovim (LazyVim)',
  'OpenCode (config saja)',
  'Helper scripts',
  'Env SOPS + age',
  'WezTerm',
  'VSCode settings'
)

if ($Help) {
  Show-Usage
  exit 0
}

$selected = @{}
foreach ($key in $order) { $selected[$key] = $false }

$validatedArgs = @()
if ($Components) {
  foreach ($arg in $Components) {
    if ([string]::IsNullOrWhiteSpace($arg)) { continue }
    $candidate = $arg.Trim().ToLowerInvariant()
    if ($candidate -eq '--help' -or $candidate -eq '/?') {
      Show-Usage
      exit 0
    }
    if ($keys -notcontains $candidate) {
      Fail "Komponen tidak dikenal: $arg"
    }
    if ($validatedArgs -notcontains $candidate) { $validatedArgs += $candidate }
  }
}

if ($Full) {
  foreach ($key in $keys) { $selected[$key] = $true }
  foreach ($key in $validatedArgs) { $selected[$key] = $true }
} elseif ($validatedArgs.Count -gt 0) {
  foreach ($key in $validatedArgs) { $selected[$key] = $true }
} elseif (-not $LazyVim) {
  if (-not (Test-InteractiveInput)) {
    Fail "stdin bukan terminal. Berikan komponen lewat argumen atau -Full."
  }
  while ($true) {
    Write-Host ""
    Write-Host "Pilih komponen yang confignya dipasang:"
    Write-Host ""
    for ($i = 0; $i -lt $keys.Count; $i++) {
      Write-Host ("  {0}) {1}" -f ($i + 1), $labels[$i])
    }
    $inputText = Read-Host "`nNomor (pisahkan koma, contoh 1,3,5), a = semua, Enter = batal"
    if ($null -eq $inputText) { break }
    $inputText = $inputText -replace '\s', ''
    if ($inputText -eq '') { break }
    if ($inputText -eq 'a' -or $inputText -eq 'A') {
      foreach ($key in $keys) { $selected[$key] = $true }
      break
    }
    $tokens = @($inputText -split ',')
    $valid = $true
    foreach ($token in $tokens) {
      if ($token -notmatch '^[0-9]+$' -or [int]$token -lt 1 -or [int]$token -gt $keys.Count) {
        Write-Host "Pilihan tidak valid: '$token'. Masukkan angka 1-$($keys.Count)."
        $valid = $false
        break
      }
    }
    if ($valid) {
      foreach ($token in $tokens) {
        $selected[$keys[[int]$token - 1]] = $true
      }
      break
    }
    foreach ($key in $keys) { $selected[$key] = $false }
  }
}

if ($LazyVim) {
  $selected['lazyvim'] = $true
  $selected['nvim'] = $false
}

$chosen = @()
foreach ($key in $order) {
  if ($selected[$key]) { $chosen += $key }
}
if ($chosen.Count -eq 0) {
  Write-Host "Tidak ada komponen dipilih."
  exit 0
}

if ($PSVersionTable.PSVersion.Major -le 5) {
  $profileTarget = $PROFILE
} else {
  $documentsDir = [Environment]::GetFolderPath('MyDocuments')
  $profileTarget = if ($documentsDir) { Join-Path $documentsDir 'WindowsPowerShell\Microsoft.PowerShell_profile.ps1' } else { $null }
}
$terminalSettingsTarget = Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json'
$binDir = Join-Path $homeDir 'bin'

foreach ($key in $chosen) {
  switch ($key) {
    'base' {
      $profileSource = Join-Path $root 'windows\powershell\profile.ps1'
      if (-not $profileTarget) { Fail "Path PowerShell profile aktif tidak ditemukan." }
      Deploy-File -Source $profileSource -Target $profileTarget

      $terminalSource = Join-Path $root 'windows\terminal\settings.json'
      Assert-ValidJson -Path $terminalSource
      Deploy-File -Source $terminalSource -Target $terminalSettingsTarget

      $starshipSource = Join-Path $root 'config\starship.toml'
      Deploy-File -Source $starshipSource -Target (Join-Path $homeDir '.config\starship.toml')
    }
    'lazyvim' {
      $nvimSource = Join-Path $root 'config\nvim'
      $nvimTarget = Join-Path $env:LOCALAPPDATA 'nvim'
      Deploy-CopyDir -Source $nvimSource -Target $nvimTarget
      if (-not (Get-Command nvim -ErrorAction SilentlyContinue)) {
        Write-Warning "Neovim belum terpasang. Jalankan .\install.ps1 -LazyVim."
      }
    }
    'nvim' {
      $nvimSource = Join-Path $root 'config\nvim'
      $nvimTarget = Join-Path $env:LOCALAPPDATA 'nvim'
      Deploy-Junction -Source $nvimSource -Target $nvimTarget
      if (-not (Get-Command nvim -ErrorAction SilentlyContinue)) {
        Write-Warning "Neovim belum terpasang. Jalankan .\install.ps1 nvim."
      }
    }
    'opencode' {
      $opencodeSource = Join-Path $root 'config\opencode\opencode.jsonc'
      $opencodeTarget = Join-Path $homeDir '.config\opencode\opencode.jsonc'
      Deploy-File -Source $opencodeSource -Target $opencodeTarget
    }
    'scripts' {
      Ensure-BinPath
      $scriptsSource = Join-Path $root 'scripts\windows'
      $files = Get-ChildItem -LiteralPath $scriptsSource -File | Where-Object { $_.Name -ne 'README.md' }
      foreach ($file in $files) {
        Deploy-File -Source $file.FullName -Target (Join-Path $binDir $file.Name)
      }
    }
    'env' {
      Ensure-BinPath
      $ageDir = Join-Path $env:APPDATA 'sops\age'
      New-Item -ItemType Directory -Force -Path $ageDir | Out-Null
      $envSource = Join-Path $root 'env\load.ps1'
      $envTarget = Join-Path $binDir 'dotfiles-env.ps1'
      Deploy-File -Source $envSource -Target $envTarget
      Write-Host "Isi env/.sops.yaml dengan public key age, lalu jalankan .\bin\dotfiles-env.ps1 [app]."
    }
    'wezterm' {
      $weztermSource = Join-Path $root 'config\wezterm'
      $weztermTarget = Join-Path $homeDir '.config\wezterm'
      Deploy-Junction -Source $weztermSource -Target $weztermTarget
      if (-not (Get-Command wezterm -ErrorAction SilentlyContinue)) {
        Write-Warning "WezTerm belum terpasang. Jalankan .\install.ps1 wezterm."
      }
      Write-Host "Font: jalankan manual .\fonts\install.ps1 setelah deploy."
    }
    'vscode' {
      $vscodeSource = Join-Path $root 'extras\vscode\settings.json'
      $vscodeTarget = Join-Path $env:APPDATA 'Code\User\settings.json'
      Assert-ValidJson -Path $vscodeSource
      Deploy-File -Source $vscodeSource -Target $vscodeTarget
    }
  }
}

if (Test-Path -LiteralPath $backupDir) {
  Write-Host "Backup config lama: $backupDir"
}
Write-Host ("Selesai deploy config: {0}" -f ($chosen -join ' '))
