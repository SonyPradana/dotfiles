param(
  [Parameter(Mandatory = $true)]
  [ValidatePattern('^\d+\.\d+$')]
  [string]$Branch
)
$ErrorActionPreference = "Stop"
$PhpRoot = Join-Path $env:USERPROFILE ".php"
$Target = Join-Path $PhpRoot $Branch
$Listing = (Invoke-WebRequest -Uri "https://windows.php.net/downloads/releases/" -UseBasicParsing).Content
$Pattern = 'href="(php-' + [regex]::Escape($Branch) + '\.(\d+)-Win32-[^"]+-x64\.zip)"'
$Candidates = @{}
foreach ($Match in [regex]::Matches($Listing, $Pattern)) {
  $Name = $Match.Groups[1].Value
  if (-not $Candidates.ContainsKey($Name)) {
    $Candidates[$Name] = [int]$Match.Groups[2].Value
  }
}
if ($Candidates.Count -eq 0) { throw "No x64 PHP $Branch release found." }
$File = ($Candidates.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1).Key
$Url = "https://windows.php.net/downloads/releases/$File"
Write-Host "Mengunduh $File..."
$Tmp = Join-Path $env:TEMP ("dotfiles-php-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force -Path $Tmp | Out-Null
$Zip = Join-Path $Tmp $File
Invoke-WebRequest -Uri $Url -OutFile $Zip -UseBasicParsing
Expand-Archive -Path $Zip -DestinationPath $Tmp -Force
New-Item -ItemType Directory -Force -Path $Target | Out-Null
Get-ChildItem -Path $Tmp -Force | Where-Object { $_.Name -notin @("php.ini", (Split-Path $Zip -Leaf)) } | ForEach-Object {
  Copy-Item -Path $_.FullName -Destination $Target -Recurse -Force
}
$ConfigSource = (Resolve-Path (Join-Path $PSScriptRoot "..\config\php.ini")).Path
$ConfigTarget = Join-Path $PhpRoot "config\php.ini"
New-Item -ItemType Directory -Force -Path (Split-Path $ConfigTarget -Parent) | Out-Null
if (-not (Test-Path $ConfigTarget)) { Copy-Item -Force $ConfigSource $ConfigTarget }
Copy-Item -Force $ConfigTarget (Join-Path $Target "php.ini")
Remove-Item -Recurse -Force $Tmp
Write-Host "PHP $File diekstrak ke $Target. Jalankan use-php.ps1 untuk memilih versi."
