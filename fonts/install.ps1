# Install Nerd Fonts listed in fonts/fonts.list for the current user.
# Downloads the official release ZIPs, copies .ttf/.otf files to
# %LOCALAPPDATA%\Microsoft\Windows\Fonts, and registers them under HKCU.
$ErrorActionPreference = 'Stop'

try {
  [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
} catch {
}

$root = $PSScriptRoot
$listPath = Join-Path $root 'fonts.list'
if (-not (Test-Path -LiteralPath $listPath -PathType Leaf)) {
  [Console]::Error.WriteLine("Error: daftar font tidak ditemukan: $listPath")
  exit 1
}

$destDir = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
$regPath = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'
New-Item -ItemType Directory -Force -Path $destDir | Out-Null

# Nerd Fonts release asset names do not always match the installed family name.
$assetMap = @{
  'BitstromWera' = 'BitstreamVeraSansMono'
}

$styleNames = @{
  'Regular'         = 'Regular'
  'Bold'            = 'Bold'
  'Italic'          = 'Italic'
  'BoldItalic'      = 'Bold Italic'
  'Oblique'         = 'Oblique'
  'BoldOblique'     = 'Bold Oblique'
  'SemiBold'        = 'SemiBold'
  'SemiBoldItalic'  = 'SemiBold Italic'
  'ExtraBold'       = 'ExtraBold'
  'ExtraBoldItalic' = 'ExtraBold Italic'
  'ExtraLight'      = 'ExtraLight'
  'ExtraLightItalic'= 'ExtraLight Italic'
  'Light'           = 'Light'
  'LightItalic'     = 'Light Italic'
  'Medium'          = 'Medium'
  'MediumItalic'    = 'Medium Italic'
  'Thin'            = 'Thin'
  'ThinItalic'      = 'Thin Italic'
  'Black'           = 'Black'
  'BlackItalic'     = 'Black Italic'
}

function Get-FontDisplayName {
  param([string]$Path)

  Add-Type -AssemblyName System.Drawing
  $collection = New-Object System.Drawing.Text.PrivateFontCollection
  try {
    $collection.AddFontFile($Path)
    $family = $collection.Families[0].Name
  } finally {
    $collection.Dispose()
  }

  $baseName = [IO.Path]::GetFileNameWithoutExtension($Path)
  $style = 'Regular'
  $dash = $baseName.LastIndexOf('-')
  if ($dash -ge 0 -and $dash -lt ($baseName.Length - 1)) {
    $style = $baseName.Substring($dash + 1)
  }
  if ($styleNames.ContainsKey($style)) {
    $style = $styleNames[$style]
  } else {
    $style = [regex]::Replace($style, '(?<=[a-z])(?=[A-Z])', ' ')
  }

  $kind = if ([IO.Path]::GetExtension($Path).ToLowerInvariant() -eq '.otf') { 'OpenType' } else { 'TrueType' }
  return "$family $style ($kind)"
}

function Test-FontFileChanged {
  param([string]$Source, [string]$Destination)
  if (-not (Test-Path -LiteralPath $Destination -PathType Leaf)) { return $true }
  $sourceItem = Get-Item -LiteralPath $Source
  $destItem = Get-Item -LiteralPath $Destination
  if ($sourceItem.Length -ne $destItem.Length) { return $true }
  $sourceHash = (Get-FileHash -LiteralPath $Source -Algorithm SHA256).Hash
  $destHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
  return $sourceHash -ne $destHash
}

function Enable-SessionFontApi {
  if ('Dotfiles.FontApi' -as [type]) { return }
  Add-Type -Namespace Dotfiles -Name FontApi -MemberDefinition @'
[DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
public static extern int AddFontResourceW(string lpFileName);
[DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
public static extern IntPtr SendMessageTimeoutW(IntPtr hWnd, uint Msg, UIntPtr wParam, IntPtr lParam, uint fuFlags, uint uTimeout, out UIntPtr lpdwResult);
'@
}

$entries = @()
foreach ($line in Get-Content -LiteralPath $listPath) {
  $name = ($line -replace '#.*$', '').Trim()
  if ($name) { $entries += $name }
}
if ($entries.Count -eq 0) {
  [Console]::Error.WriteLine("Error: fonts/fonts.list kosong.")
  exit 1
}

$tmpRoot = Join-Path $env:TEMP ("dotfiles-fonts-" + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $tmpRoot | Out-Null
$installedPaths = @()
$failures = @()
$progressPreference = $ProgressPreference
$ProgressPreference = 'SilentlyContinue'

try {
  foreach ($name in $entries) {
    $asset = if ($assetMap.ContainsKey($name)) { $assetMap[$name] } else { $name }
    $workDir = Join-Path $tmpRoot $name
    $zipPath = Join-Path $tmpRoot ($asset + '.zip')
    $extractDir = Join-Path $workDir 'extract'
    New-Item -ItemType Directory -Force -Path $extractDir | Out-Null

    try {
      Write-Host "Mengunduh font $name ($asset)..."
      $url = "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/$asset.zip"
      Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $zipPath
      Expand-Archive -LiteralPath $zipPath -DestinationPath $extractDir -Force

      $fontFiles = Get-ChildItem -LiteralPath $extractDir -Recurse -File |
        Where-Object { $_.Extension -match '^\.(ttf|otf)$' } |
        Sort-Object FullName
      if (-not $fontFiles) {
        throw "Tidak ada file .ttf/.otf di dalam $asset.zip"
      }

      $registry = Get-ItemProperty -Path $regPath -ErrorAction SilentlyContinue
      foreach ($fontFile in $fontFiles) {
        $destPath = Join-Path $destDir $fontFile.Name
        if (Test-FontFileChanged -Source $fontFile.FullName -Destination $destPath) {
          Copy-Item -LiteralPath $fontFile.FullName -Destination $destPath -Force
        } else {
          Write-Host "  Sudah ada: $($fontFile.Name)"
        }

        $displayName = Get-FontDisplayName -Path $destPath
        $existing = $null
        if ($registry) {
          $prop = $registry.PSObject.Properties[$displayName]
          if ($prop) { $existing = [string]$prop.Value }
        }
        if ($existing -ne $destPath) {
          New-ItemProperty -Path $regPath -Name $displayName -Value $destPath -PropertyType String -Force | Out-Null
        }
        if ($installedPaths -notcontains $destPath) { $installedPaths += $destPath }
      }
      Write-Host "Font $name selesai ($($fontFiles.Count) file)."
    } catch {
      $failures += "$name`: $($_.Exception.Message)"
      [Console]::Error.WriteLine("Error font $name`: $($_.Exception.Message)")
    }
  }

  if ($installedPaths.Count -gt 0) {
    try {
      Enable-SessionFontApi
      foreach ($path in $installedPaths) {
        [void][Dotfiles.FontApi]::AddFontResourceW($path)
      }
      $result = [UIntPtr]::Zero
      [void][Dotfiles.FontApi]::SendMessageTimeoutW([IntPtr]0xffff, 0x001D, [UIntPtr]::Zero, [IntPtr]::Zero, 2, 1000, [ref]$result)
    } catch {
      Write-Warning "Font terdaftar, tetapi gagal dimuat ke sesi sekarang: $($_.Exception.Message)"
    }
  }
} finally {
  $ProgressPreference = $progressPreference
  Remove-Item -LiteralPath $tmpRoot -Recurse -Force -ErrorAction SilentlyContinue
}

if ($failures.Count -gt 0) {
  [Console]::Error.WriteLine("Error: sebagian font gagal dipasang: $($failures -join '; ')")
  exit 1
}
Write-Host "Font selesai dipasang ($($installedPaths.Count) file) di $destDir. Restart terminal bila belum muncul."
