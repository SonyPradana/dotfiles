$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$ListFile = Join-Path $Root "fonts.list"
$FontDir = Join-Path $env:LOCALAPPDATA "Microsoft\Windows\Fonts"
$RegistryPath = "HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts"
New-Item -ItemType Directory -Force -Path $FontDir | Out-Null
New-Item -Path $RegistryPath -Force | Out-Null

Get-Content $ListFile | ForEach-Object {
  $Name = ($_ -replace "#.*$", "").Trim()
  if (-not $Name) { return }
  Write-Host "Mengunduh font $Name..."
  $Tmp = Join-Path $env:TEMP ("dotfiles-font-" + [guid]::NewGuid().ToString("N"))
  New-Item -ItemType Directory -Force -Path $Tmp | Out-Null
  $Zip = Join-Path $Tmp "$Name.zip"
  $Url = "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/$Name.zip"
  Invoke-WebRequest -Uri $Url -OutFile $Zip
  Expand-Archive -Path $Zip -DestinationPath $Tmp -Force
  Get-ChildItem -Path $Tmp -Include *.ttf,*.otf -Recurse | ForEach-Object {
    $Dest = Join-Path $FontDir $_.Name
    Copy-Item -Force $_.FullName $Dest
    $FontName = [System.IO.Path]::GetFileNameWithoutExtension($_.Name)
    New-ItemProperty -Path $RegistryPath -Name "$FontName (TrueType)" -Value $Dest -PropertyType String -Force | Out-Null
  }
  Remove-Item -Recurse -Force $Tmp
}
Write-Host "Font selesai dipasang. Restart aplikasi agar font terbaca."
