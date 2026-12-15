param(
  [string]$Url,
  [string]$ZipPath,
  [string]$Branch = "2.4"
)
$ErrorActionPreference = "Stop"
$ApacheRoot = Join-Path $env:USERPROFILE ".apache"
$Target = Join-Path $ApacheRoot $Branch
if (-not $Url -and -not $ZipPath) { throw "Berikan -Url atau -ZipPath untuk zip resmi Apache." }
$Tmp = Join-Path $env:TEMP ("dotfiles-apache-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force -Path $Tmp | Out-Null
$Zip = if ($ZipPath) { $ZipPath } else {
  $Download = Join-Path $Tmp "apache.zip"
  Invoke-WebRequest -Uri $Url -OutFile $Download -UseBasicParsing
  $Download
}
Expand-Archive -Path $Zip -DestinationPath $Tmp -Force
$Source = Get-ChildItem -Path $Tmp -Recurse -Filter "httpd.exe" | Select-Object -First 1
if (-not $Source) { throw "httpd.exe tidak ditemukan di arsip." }
$SourceRoot = Split-Path -Parent (Split-Path -Parent $Source.FullName)
New-Item -ItemType Directory -Force -Path $Target | Out-Null
Copy-Item -Path (Join-Path $SourceRoot "*") -Destination $Target -Recurse -Force
$ConfigTarget = Join-Path $ApacheRoot "config\httpd.conf"
New-Item -ItemType Directory -Force -Path (Split-Path $ConfigTarget -Parent) | Out-Null
if (-not (Test-Path $ConfigTarget)) {
  Copy-Item -Force (Join-Path $PSScriptRoot "..\config\httpd.conf") $ConfigTarget
}
Remove-Item -Recurse -Force $Tmp
Write-Host "Apache diekstrak ke $Target."
