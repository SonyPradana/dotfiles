<#
.SYNOPSIS
TODO(windows): skeleton helper PHP multi-version via Scoop.

Rencana:
- pastikan Scoop tersedia
- tambah bucket versions
- install paket versions/phpXX sesuai argumen versi
- tampilkan instruksi switch: scoop reset phpXX
- jangan pakai Apache/MariaDB; jangan download zip manual
#>
param(
  [Parameter(ValueFromRemainingArguments = $true)]
  [string[]]$Versions
)

Write-Error "PHP Windows helper belum diimplementasikan. Lihat README.md dan windows/AGENT_TODO.md."
exit 1
