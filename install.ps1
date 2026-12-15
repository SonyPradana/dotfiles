<#
.SYNOPSIS
Windows installer skeleton for the dotfiles.

TODO(windows): read windows/AGENT_TODO.md and implement this following install.sh behavior:
- numbered component selection, positional components, and -Full
- core components: base, nvim, opencode, scripts, env
- optional components after configs are filled: wezterm, vscode, php, toolchain
- Scoop bootstrap + packages from windows/scoop.json, grouped prompt
- backup existing targets to %USERPROFILE%\.dotfiles-backup\<timestamp>\
- directory deploy with junctions; file deploy with hardlink/copy fallback
- ensure %USERPROFILE%\bin in user PATH for helper/env scripts
- config deployments:
  base     -> lazygit config, PowerShell profile, Windows Terminal settings (backup)
  wezterm  -> ~/.config/wezterm + fonts/install.ps1
  nvim     -> %LOCALAPPDATA%\nvim
  opencode -> %USERPROFILE%\.config\opencode
  scripts  -> helper scripts under %USERPROFILE%\bin
  env      -> env loader under %USERPROFILE%\bin + ~/.config/sops/age
  vscode   -> copy extras/vscode/settings.json with backup
  php      -> Scoop versions bucket + scoop reset (no Apache/MariaDB)
  toolchain-> Scoop rust + mingw fallback only
#>

param(
  [switch]$Full,
  [Parameter(Position = 0, ValueFromRemainingArguments = $true)]
  [string[]]$Components
)

Write-Error "Windows installer belum diimplementasikan. Lanjutkan dari skeleton ini sesuai windows/AGENT_TODO.md."
exit 1
