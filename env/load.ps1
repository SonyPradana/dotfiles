param(
  [Parameter(ValueFromRemainingArguments = $true)]
  [string[]]$Apps
)

# Load env/common.env if present, then env/groups/<app>.env for each app.
# Secrets are decrypted to stdout in memory and never written to disk.
$ErrorActionPreference = 'Stop'

function Find-DotfilesEnvDir {
  param([string]$ScriptPath)

  $candidates = New-Object System.Collections.Generic.List[string]

  if ($PSScriptRoot) {
    if (Test-Path -LiteralPath (Join-Path $PSScriptRoot 'groups') -PathType Container) {
      $candidates.Add($PSScriptRoot)
    }
  }

  if ($ScriptPath -and (Get-Command fsutil.exe -ErrorAction SilentlyContinue)) {
    try {
      $previousErrorAction = $ErrorActionPreference
      $ErrorActionPreference = 'Continue'
      try {
        $links = & fsutil.exe hardlink list $ScriptPath 2>$null
        $hardlinkExit = $LASTEXITCODE
      } finally {
        $ErrorActionPreference = $previousErrorAction
      }
      if ($hardlinkExit -eq 0) {
        foreach ($line in @($links)) {
          $candidate = ([string]$line).Trim()
          if (-not $candidate) { continue }
          if ($candidate -notmatch '^[A-Za-z]:\\') {
            $candidate = Join-Path ($env:SystemDrive + '\') $candidate.TrimStart('\')
          }
          $dir = Split-Path -Parent $candidate
          if ($dir -and (Test-Path -LiteralPath (Join-Path $dir 'groups') -PathType Container)) {
            $candidates.Add($dir)
          }
        }
      }
    } catch {
    }
  }

  if ($env:DOTFILES_ROOT) {
    $fromRoot = Join-Path $env:DOTFILES_ROOT 'env'
    if (Test-Path -LiteralPath $fromRoot -PathType Container) {
      $candidates.Add($fromRoot)
    }
  }

  foreach ($candidate in $candidates) {
    return $candidate
  }
  throw "Folder env repo tidak ditemukan. Jalankan langsung dari repo, atau set DOTFILES_ROOT ke root repo."
}

$envDir = Find-DotfilesEnvDir -ScriptPath $PSCommandPath
$files = @()

$commonFile = Join-Path $envDir 'common.env'
if (Test-Path -LiteralPath $commonFile -PathType Leaf) {
  $files += $commonFile
}

$appList = @()
if ($Apps) {
  foreach ($app in $Apps) {
    if ($null -eq $app -or $app -eq '') { continue }
    $appList += $app
  }
}

if ($appList.Count -eq 0) {
  if ($files.Count -eq 0) {
    throw "Pemakaian: .\env\load.ps1 [app ...]`nBuat env/common.env atau env/groups/<app>.env dulu."
  }
} else {
  foreach ($app in $appList) {
    if ($app -notmatch '^[A-Za-z0-9._-]+$') {
      throw "Nama app tidak valid: $app"
    }
    $file = Join-Path (Join-Path $envDir 'groups') ($app + '.env')
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) {
      throw "File env tidak ditemukan: $file"
    }
    $files += $file
  }
}

if (-not (Get-Command sops -ErrorAction SilentlyContinue)) {
  throw "sops belum terpasang."
}

if (-not $env:SOPS_AGE_KEY_FILE -and $env:APPDATA) {
  $defaultAgeKey = Join-Path $env:APPDATA 'sops\age\keys.txt'
  if (Test-Path -LiteralPath $defaultAgeKey -PathType Leaf) {
    $env:SOPS_AGE_KEY_FILE = $defaultAgeKey
  }
}

foreach ($file in $files) {
  $previousErrorAction = $ErrorActionPreference
  $ErrorActionPreference = 'Continue'
  try {
    $decrypted = & sops -d --input-type dotenv --output-type dotenv $file 2>$null
    $code = $LASTEXITCODE
  } finally {
    $ErrorActionPreference = $previousErrorAction
  }
  if ($code -ne 0) {
    throw "Gagal decrypt: $file"
  }

  foreach ($line in @($decrypted)) {
    $text = [string]$line
    if ($text -match '^\s*(?:export\s+)?([A-Za-z_][A-Za-z0-9_]*)=(.*)$') {
      $key = $Matches[1]
      $value = $Matches[2].TrimEnd("`r")
      if ($value.Length -ge 2) {
        $doubleQuoted = $value.StartsWith('"') -and $value.EndsWith('"')
        $singleQuoted = $value.StartsWith("'") -and $value.EndsWith("'")
        if ($doubleQuoted -or $singleQuoted) {
          $value = $value.Substring(1, $value.Length - 2)
        }
      }
      Set-Item -Path ("Env:" + $key) -Value $value
    }
  }
}
