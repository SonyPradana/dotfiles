<#
.SYNOPSIS
TODO(windows): update PHP Windows x64 Thread Safe zip.

Requirements agreed in design:
- parameter -Branch like 8.1 or 8.2
- resolve latest patch from https://windows.php.net/downloads/releases/ (or releases.json)
- download/extract into %USERPROFILE%\.php\<branch>\
- preserve config at %USERPROFILE%\.php\config\php.ini
- copy/link php.ini into version folder after extract
- do not compile; use official zip
#>
param([Parameter(Mandatory = $true)][string]$Branch)
Write-Error "update-php.ps1 belum diimplementasikan."
exit 1
