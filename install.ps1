<#
.SYNOPSIS
Windows package installer skeleton for the dotfiles.

TODO(windows): read windows/AGENT_TODO.md and implement packages only:
- numbered component selection, positional components, and -Full
- core components: base, nvim, opencode, scripts, env
- optional components after configs are filled: wezterm, vscode, php, toolchain
- -LazyVim switch: install packages needed for LazyVim per official requirements
- Scoop bootstrap + packages from windows/scoop.json, grouped prompt
- no config deployment, no backup, no PATH edit for config helpers
For config deployment/update use deploy.ps1.
#>

param(
  [switch]$Full,
  [Parameter(Position = 0, ValueFromRemainingArguments = $true)]
  [string[]]$Components
)

Write-Error "Windows package installer belum diimplementasikan. Lanjutkan dari skeleton ini sesuai windows/AGENT_TODO.md."
exit 1
