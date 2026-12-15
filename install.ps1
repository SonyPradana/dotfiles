<#
.SYNOPSIS
Windows installer skeleton for the dotfiles.

TODO(windows): implement this following install.sh behavior:
- interactive numbered list selection with components: base, wezterm, nvim, opencode,
  scripts, env, vscode, php, apache, mariadb
- positional components and -Full mode
- Scoop bootstrap + package list from windows/scoop.json
- config deployment:
  base     -> ~/.gitconfig, ~/.config/starship.toml, ~/.config/lazygit/config.yml,
              PowerShell profile, Windows Terminal settings.json
  wezterm  -> ~/.config/wezterm + fonts/install.ps1
  nvim     -> %LOCALAPPDATA%\nvim
  opencode -> ~/.config/opencode
  scripts  -> helper scripts under ~/bin (or documented location)
  env      -> %USERPROFILE%\.config\sops\age + env/load.ps1 location
  vscode   -> %APPDATA%\Code\User\settings.json copy with backup
  php      -> ~/.php/config/php.ini
  apache   -> ~/.apache/config/httpd.conf
  mariadb  -> ~/.mariadb/config/my.ini + ~/.mariadb/data
- backup existing targets to %USERPROFILE%\.dotfiles-backup\<timestamp>\
#>

param(
  [switch]$Full,
  [Parameter(Position = 0, ValueFromRemainingArguments = $true)]
  [string[]]$Components
)

Write-Error "Windows installer belum diimplementasikan. Lanjutkan dari skeleton ini."
exit 1
