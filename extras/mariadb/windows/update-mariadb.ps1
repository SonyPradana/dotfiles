param(
  [string]$Url,
  [string]$ZipPath,
  [string]$Branch = "10.11"
)
$ErrorActionPreference = "Stop"
$MariaRoot = Join-Path $env:USERPROFILE ".mariadb"
$Target = Join-Path $MariaRoot $Branch
if (-not $Url -and -not $ZipPath) { throw "Berikan -Url atau -ZipPath untuk zip resmi MariaDB." }
$Tmp = Join-Path $env:TEMP ("dotfiles-mariadb-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force -Path $Tmp | Out-Null
$Zip = if ($ZipPath) { $ZipPath } else {
  $Download = Join-Path $Tmp "mariadb.zip"
  Invoke-WebRequest -Uri $Url -OutFile $Download -UseBasicParsing
  $Download
}
Expand-Archive -Path $Zip -DestinationPath $Tmp -Force
$Source = Get-ChildItem -Path $Tmp -Recurse -Filter "mysqld.exe" | Select-Object -First 1
if (-not $Source) { throw "mysqld.exe tidak ditemukan di arsip." }
$SourceRoot = Split-Path -Parent (Split-Path -Parent $Source.FullName)
New-Item -ItemType Directory -Force -Path $Target | Out-Null
Copy-Item -Path (Join-Path $SourceRoot "*") -Destination $Target -Recurse -Force
$ConfigTarget = Join-Path $MariaRoot "config\my.ini"
New-Item -ItemType Directory -Force -Path (Split-Path $ConfigTarget -Parent) | Out-Null
if (-not (Test-Path $ConfigTarget)) {
  Copy-Item -Force (Join-Path $PSScriptRoot "..\config\my.ini") $ConfigTarget
}
New-Item -ItemType Directory -Force -Path (Join-Path $MariaRoot "data") | Out-Null
Remove-Item -Recurse -Force $Tmp
Write-Host "MariaDB diekstrak ke $Target."
