<#
.SYNOPSIS
Windows config deploy/update skeleton for the dotfiles.

TODO(windows): read windows/AGENT_TODO.md and implement config deployment only:
- numbered component selection, positional components, and -Full
- core components: base, nvim, opencode, scripts, env
- optional components after configs are filled: wezterm, vscode, php, toolchain
- -LazyVim switch: copy config/nvim to %LOCALAPPDATA%\nvim with backup (not junction), like official LazyVim
- backup existing targets to %USERPROFILE%\.dotfiles-backup\<timestamp>\
- directory deploy with junctions; file deploy with hardlink/copy fallback
- ensure %USERPROFILE%\bin in user PATH for helper/env scripts
- no Scoop package installation; for packages use install.ps1
- config deployments:
  base     -> PowerShell profile, Windows Terminal settings (backup)
  wezterm  -> ~/.config/wezterm + fonts/install.ps1
  nvim     -> %LOCALAPPDATA%\nvim
  opencode -> %USERPROFILE%\.config\opencode\opencode.jsonc (hanya file config ini)
  scripts  -> helper scripts under %USERPROFILE%\bin
  env      -> env loader under %USERPROFILE%\bin + ~/.config/sops/age
  vscode   -> copy extras/vscode/settings.json with backup
  php      -> copy PHP config template if needed; packages via install.ps1/Scoop
  toolchain-> no config; extras only
#>

param(
  [switch]$Full,
  [Parameter(Position = 0, ValueFromRemainingArguments = $true)]
  [string[]]$Components
)

Write-Error "Windows config deployer belum diimplementasikan. Lanjutkan dari skeleton ini sesuai windows/AGENT_TODO.md."
exit 1
