<#
.SYNOPSIS
TODO(windows): switch active PHP version.

- validate %USERPROFILE%\.php\<version>\ exists
- update junction %USERPROFILE%\.php\php -> <version>
- ensure php.ini exists for that version
#>
param([Parameter(Mandatory = $true)][string]$Version)
Write-Error "use-php.ps1 belum diimplementasikan."
exit 1
