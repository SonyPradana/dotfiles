local wezterm = require("wezterm")
local config = wezterm.config_builder()
local is_windows = wezterm.target_triple:find("windows") ~= nil

config.font = wezterm.font("JetBrainsMono Nerd Font")
config.font_size = 12.0
config.color_scheme = "Tokyo Night"
config.hide_tab_bar_if_only_one_tab = true

if is_windows then
  config.default_prog = { "powershell.exe", "-NoLogo" }
else
  local shell = os.getenv("SHELL") or "bash"
  config.default_prog = { shell, "-l" }
end

return config
