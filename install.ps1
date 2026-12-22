<#
.SYNOPSIS
Windows package installer for the dotfiles.

Pasang paket/aplikasi saja lewat Scoop (dan Vite+ untuk komponen base).
Tidak deploy config, tidak backup, tidak mengubah PATH helper/config.
Untuk config gunakan deploy.ps1.
#>
param(
  [switch]$Full,
  [switch]$LazyVim,
  [switch]$DryRun,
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
Pemakaian: .\install.ps1 [komponen...] [-Full] [-LazyVim] [-DryRun]
Komponen: base nvim scripts env wezterm fonts php toolchain apps
  base      paket dasar (git, lazygit, starship, 7zip, btop, gh) + Vite+ (Node.js + pnpm)
  nvim      Neovim + dependensi
  scripts   dependensi helper (Scoop)
  env       SOPS + age
  wezterm   WezTerm
  fonts     Nerd Font via Scoop bucket nerd-fonts
  php       extras manual: PHP 8.2 via Scoop versions (multi-versi: extras/php/windows/setup.ps1)
  toolchain extras manual: rustup-gnu + MinGW + Go via Scoop
  apps      extras manual: HeidiSQL + RustDesk via Scoop
-Full      pilih komponen inti (base, nvim, scripts, env, wezterm, fonts); extras tetap manual
-LazyVim   pasang kebutuhan LazyVim sesuai dokumentasi resmi
-DryRun    tampilkan rencana tanpa bootstrap/install apa pun
Catatan: opencode, bun, dan vscode dipasang manual/native di luar installer ini.
Script ini hanya memasang paket/aplikasi. Untuk memasang config, jalankan .\deploy.ps1.
Tanpa argumen: pilih nomor komponen secara interaktif.
"@
}

function Test-InteractiveInput {
  try {
    return -not [Console]::IsInputRedirected
  } catch {
    return [Environment]::UserInteractive
  }
}

function Read-WebText {
  param([string]$Uri)
  $response = Invoke-WebRequest -UseBasicParsing -Uri $Uri
  if ($response.Content -is [byte[]]) {
    return [Text.Encoding]::UTF8.GetString($response.Content)
  }
  return [string]$response.Content
}

$root = $PSScriptRoot
$scoopConfigPath = Join-Path $root 'windows\scoop.json'
if (-not (Test-Path -LiteralPath $scoopConfigPath -PathType Leaf)) {
  Fail "Config Scoop tidak ditemukan: $scoopConfigPath"
}
try {
  $scoopConfig = Get-Content -LiteralPath $scoopConfigPath -Raw | ConvertFrom-Json
} catch {
  Fail "JSON Scoop tidak valid: $scoopConfigPath ($($_.Exception.Message))"
}

$packagesByComponent = @{}
foreach ($prop in $scoopConfig.packages.PSObject.Properties) {
  $packagesByComponent[$prop.Name] = @($prop.Value)
}
$scoopBuckets = @($scoopConfig.buckets)

$keys = @('base', 'nvim', 'scripts', 'env', 'wezterm', 'fonts', 'php', 'toolchain', 'apps')
$coreKeys = @('base', 'nvim', 'scripts', 'env', 'wezterm', 'fonts')
$order = @('base', 'lazyvim', 'nvim', 'scripts', 'env', 'wezterm', 'fonts', 'php', 'toolchain', 'apps')
$labels = @(
  'Paket dasar (git, lazygit, starship, 7zip, btop, gh, Vite+)',
  'Neovim + dependensi',
  'Helper scripts',
  'Env SOPS + age',
  'WezTerm',
  'Font Nerd via Scoop (JetBrainsMono, BitstromWera, Arimo)',
  'PHP - extras manual (default 8.2)',
  'Toolchain Rust (rustup-gnu) + MinGW + Go - extras manual',
  'Aplikasi GUI - extras manual (HeidiSQL, RustDesk)'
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
  foreach ($key in $coreKeys) { $selected[$key] = $true }
  foreach ($key in $validatedArgs) { $selected[$key] = $true }
} elseif ($validatedArgs.Count -gt 0) {
  foreach ($key in $validatedArgs) { $selected[$key] = $true }
} elseif (-not $LazyVim) {
  if (-not (Test-InteractiveInput)) {
    Fail "stdin bukan terminal. Berikan komponen lewat argumen atau -Full."
  }
  while ($true) {
    Write-Host ""
    Write-Host "Pilih komponen yang paketnya dipasang:"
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

if ($LazyVim) { $selected['lazyvim'] = $true }

$chosen = @()
foreach ($key in $order) {
  if ($selected[$key]) { $chosen += $key }
}
if ($chosen.Count -eq 0) {
  Write-Host "Tidak ada komponen dipilih."
  exit 0
}

$packages = @()
foreach ($component in $chosen) {
  if (-not $packagesByComponent.ContainsKey($component)) { continue }
  foreach ($pkg in @($packagesByComponent[$component])) {
    $n = [string]$pkg
    if (-not $n) { continue }
    if ($n -match '(^|/)(opencode|bun|vscode)$') { continue }
    if ($packages -notcontains $n) { $packages += $n }
  }
}

$commandMap = @{
  'git'                      = @('git')
  'extras/lazygit'           = @('lazygit')
  'starship'                 = @('starship')
  '7zip'                     = @('7z')
  'btop'                     = @('btop')
  'gh'                       = @('gh')
  'extras/wezterm'           = @('wezterm')
  'neovim'                   = @('nvim')
  'tree-sitter'              = @('tree-sitter')
  'ripgrep'                  = @('rg')
  'fd'                       = @('fd')
  'fzf'                      = @('fzf')
  'sops'                     = @('sops')
  'extras/age'               = @('age')
  'JetBrainsMono-NF'         = @()
  'BitstreamVeraSansMono-NF' = @()
  'Arimo-NF'                 = @()
  'versions/php82'           = @('php')
  'extras/vcredist2022'      = @()
  'rustup-gnu'               = @('rustc', 'cargo')
  'mingw'                    = @('gcc')
  'go'                       = @('go')
  'extras/heidisql'          = @('heidisql')
  'extras/rustdesk'          = @()
}

$hasVp = [bool](Get-Command vp -ErrorAction SilentlyContinue)
$installVite = [bool]$selected['base'] -and -not $hasVp
$viteCommand = 'irm https://vite.plus/ps1 | iex'

if ($DryRun) {
  Write-Host "DryRun: tidak ada perubahan yang dilakukan."
  Write-Host ("Komponen dipilih: {0}" -f ($chosen -join ' '))
  Write-Host ""
  Write-Host "Rencana paket Scoop:"
  if ($packages.Count -eq 0) {
    Write-Host "  (tidak ada paket Scoop)"
  } else {
    foreach ($pkg in $packages) {
      $commands = @()
      if ($commandMap.ContainsKey($pkg)) { $commands = @($commandMap[$pkg]) }
      if ($commands.Count -eq 0) {
        $status = "tanpa command (runtime/registry)"
      } else {
        $parts = @()
        foreach ($cmd in $commands) {
          $found = Get-Command $cmd -ErrorAction SilentlyContinue
          if ($found) {
            $parts += ("{0}=ADA ({1})" -f $cmd, $found.Source)
          } else {
            $parts += ("{0}=BELUM ADA" -f $cmd)
          }
        }
        $status = $parts -join ', '
      }
      Write-Host ("  - {0} [{1}]" -f $pkg, $status)
    }
  }
  Write-Host ""
  Write-Host "Vite+:"
  if (-not $selected['base']) {
    Write-Host "  tidak dipilih"
  } elseif ($hasVp) {
    $vpCmd = Get-Command vp -ErrorAction SilentlyContinue
    Write-Host ("  sudah ada: {0} (lewati)" -f $vpCmd.Source)
  } else {
    Write-Host ("  {0} (VP_NODE_MANAGER=yes) [vp=BELUM ADA]" -f $viteCommand)
  }
  Write-Host ""
  Write-Host "Perintah yang akan dijalankan (tidak dieksekusi saat DryRun):"
  if ($packages.Count -gt 0) {
    $scoopFound = Get-Command scoop -ErrorAction SilentlyContinue
    if (-not $scoopFound) {
      Write-Host "  bootstrap Scoop: irm https://get.scoop.sh | iex"
    }
    foreach ($bucket in $scoopBuckets) {
      Write-Host ("  scoop bucket add {0} (bila belum ada)" -f $bucket)
    }
    Write-Host ("  scoop install {0}" -f ($packages -join ' '))
  }
  if ($installVite) {
    Write-Host ("  {0}  (dengan VP_NODE_MANAGER=yes)" -f $viteCommand)
  }
  exit 0
}

$shouldInstall = $false
if ($packages.Count -gt 0 -or $installVite) {
  if ($Full) {
    $shouldInstall = $true
  } elseif (Test-InteractiveInput) {
    $summaryParts = @()
    if ($packages.Count -gt 0) { $summaryParts += ("Scoop: " + ($packages -join ' ')) }
    if ($installVite) { $summaryParts += "Vite+ (Node.js + pnpm)" }
    $summary = $summaryParts -join '; '
    $answer = Read-Host "Install paket ($summary)? (y/N)"
    if ($answer -match '^(?i:y|yes)$') { $shouldInstall = $true }
  } else {
    [Console]::Error.WriteLine("Paket tidak dipasang (non-interaktif). Berikan -Full untuk memasang otomatis atau jalankan di terminal interaktif.")
  }
}

if ($shouldInstall) {
  if ($packages.Count -gt 0) {
    if (-not (Get-Command scoop -ErrorAction SilentlyContinue)) {
      Write-Host "Scoop belum ada, bootstrap resmi..."
      $bootstrap = Read-WebText -Uri 'https://get.scoop.sh'
      Invoke-Expression $bootstrap
      $shimDir = if ($env:SCOOP) { Join-Path $env:SCOOP 'shims' } else { Join-Path $env:USERPROFILE 'scoop\shims' }
      if ((Test-Path -LiteralPath $shimDir) -and (($env:Path -split ';') -notcontains $shimDir)) {
        $env:Path = "$shimDir;$env:Path"
      }
      if (-not (Get-Command scoop -ErrorAction SilentlyContinue)) {
        Fail "Scoop belum ditemukan setelah bootstrap. Buka terminal baru lalu jalankan ulang."
      }
    }

    $previousErrorAction = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
      $bucketOutput = & scoop bucket list 2>$null
      $bucketListExit = $LASTEXITCODE
    } finally {
      $ErrorActionPreference = $previousErrorAction
    }
    if ($bucketListExit -ne 0) { Fail "Gagal membaca daftar bucket Scoop." }
    $existingBuckets = @()
    foreach ($line in @($bucketOutput)) {
      if ([string]$line -match '^\s*([^\s]+)\s+') {
        $existingBuckets += $Matches[1].ToLowerInvariant()
      }
    }
    foreach ($bucket in $scoopBuckets) {
      $bucketName = [string]$bucket
      if ($existingBuckets -contains $bucketName.ToLowerInvariant()) { continue }
      Write-Host "Menambah bucket Scoop: $bucketName"
      & scoop bucket add $bucketName
      if ($LASTEXITCODE -ne 0) { Fail "Gagal menambah bucket Scoop: $bucketName" }
    }

    Write-Host ("Memasang paket Scoop: {0}" -f ($packages -join ' '))
    & scoop install @packages
    if ($LASTEXITCODE -ne 0) { Fail "scoop install gagal." }
  }

  if ($installVite) {
    Write-Host "Memasang Vite+ (Node.js + pnpm) lewat official installer..."
    $previousNodeManager = $env:VP_NODE_MANAGER
    $env:VP_NODE_MANAGER = 'yes'
    $global:LASTEXITCODE = 0
    try {
      $viteInstaller = Read-WebText -Uri 'https://vite.plus/ps1'
      Invoke-Expression $viteInstaller
      $viteExitCode = $LASTEXITCODE
    } finally {
      if ($null -eq $previousNodeManager) {
        Remove-Item Env:VP_NODE_MANAGER -ErrorAction SilentlyContinue
      } else {
        $env:VP_NODE_MANAGER = $previousNodeManager
      }
    }
    if ($viteExitCode -and $viteExitCode -ne 0) { Fail "Instalasi Vite+ gagal." }
  }
}

$deployParts = @()
if ($selected['lazyvim']) { $deployParts += '-LazyVim' }
foreach ($key in $chosen) {
  switch ($key) {
    'base' { $deployParts += 'base' }
    'lazyvim' { }
    'nvim' { if (-not $selected['lazyvim']) { $deployParts += 'nvim' } }
    'scripts' { $deployParts += 'scripts' }
    'env' { $deployParts += 'env' }
    'wezterm' { $deployParts += 'wezterm' }
    'fonts' { }
    'php' { }
    'toolchain' { }
    'apps' { }
  }
}
if ($deployParts.Count -gt 0) {
  Write-Host ("Lanjut deploy config: .\deploy.ps1 {0}" -f ($deployParts -join ' '))
} else {
  Write-Host "Selesai paket dasar. Tidak ada config yang perlu dideploy untuk komponen ini."
}
