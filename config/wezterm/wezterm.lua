-- ~/.config/wezterm/wezterm.lua
-- Kanagawa (dark) + copy/paste nyaman untuk SSH dan lokal + PowerShell default

local wezterm = require("wezterm")
local act = wezterm.action
local config = wezterm.config_builder()

-- ── TEMA ──────────────────────────────────────────────
-- 'Kanagawa (Gogh)' = Kanagawa Wave (varian dark).
-- Alternatif dark: 'Kanagawa Dragon (Gogh)'
config.color_scheme = "Kanagawa (Gogh)"

config.colors = {
	split = "#957fb8",
	compose_cursor = "#c0a36e",
	scrollbar_thumb = "#2a2a37",
	visual_bell = "#c34043",
	tab_bar = {
		background = "#1f1f28",
		active_tab = { bg_color = "#2a2a37", fg_color = "#dcd7ba", intensity = "Bold" },
		inactive_tab = { bg_color = "#1f1f28", fg_color = "#727169" },
		inactive_tab_hover = { bg_color = "#2a2a37", fg_color = "#c8c093" },
		new_tab = { bg_color = "#1f1f28", fg_color = "#727169" },
		new_tab_hover = { bg_color = "#2a2a37", fg_color = "#c8c093" },
	},
}

-- ── FONT & TAMPILAN ───────────────────────────────────
config.font = wezterm.font_with_fallback({
	"JetBrainsMono Nerd Font",
	"JetBrains Mono",
	"Cascadia Code",
	"Consolas",
})
config.font_size = 11.0
config.line_height = 1.05
config.warn_about_missing_glyphs = false

config.window_decorations = "RESIZE"
config.window_padding = { left = 8, right = 8, top = 6, bottom = 6 }

-- ── FIX FLICKER / CRASH STARTUP (Intel GPU) ───────────────────────
-- Ditambahkan 2026-11-18.
-- Masalah: wezterm-gui.exe crash 0xc0000005 di igxelpicd64.dll
--          (Intel UHD Graphics driver 32.0.101.6556), sehingga window
--          muncul lalu tertutup sendiri 4-5x saat startup. Transparansi
--          + renderer GPU juga memicu flicker.
--
-- CARA ROLLBACK:
--   1. Hapus baris `config.front_end = 'Software'` di bawah
--      (biar kembali ke default GPU: WebGPU/OpenGL).
--   2. Kembalikan `config.window_background_opacity = 0.97`.
-- Atau setelah driver Intel di-update, bisa coba `config.front_end = 'OpenGL'`.
config.front_end = "Software"
config.window_background_opacity = 0.85
-- ──────────────────────────────────────────────────────────────────

config.hide_tab_bar_if_only_one_tab = false
config.use_fancy_tab_bar = false
config.enable_scroll_bar = false
config.scrollback_lines = 10000
config.default_cursor_style = "BlinkingBar"
config.cursor_blink_rate = 500
config.term = "xterm-256color"

config.inactive_pane_hsb = { saturation = 0.8, brightness = 0.75 }

-- ── SHELL DEFAULT ─────────────────────────────────────
-- Windows -> PowerShell 7 (pwsh) jika ada, fallback ke PowerShell 5.1
if wezterm.target_triple == "x86_64-pc-windows-msvc" then
	-- PowerShell 7 (direkomendasikan, lebih cepat)
	local pwsh7 = "C:\\Program Files\\PowerShell\\7\\pwsh.exe"
	-- Windows PowerShell 5.1 (bawaan Windows, selalu ada)
	local pwsh5 = "C:\\Windows\\System32\\WindowsPowerShell\\v1.0\\powershell.exe"

	-- Cek apakah pwsh7 ada dengan os.execute (lebih reliable)
	local has7 = os.execute('if exist "' .. pwsh7 .. '" exit 0') == 0
	local has5 = os.execute('if exist "' .. pwsh5 .. '" exit 0') == 0

	if has7 then
		config.default_prog = { pwsh7, "-NoLogo" }
		wezterm.log_info("Using PowerShell 7: " .. pwsh7)
	else
		config.default_prog = { pwsh5, "-NoLogo" }
		wezterm.log_info("Using PowerShell 5.1: " .. pwsh5)
	end
end

-- ── KEYBINDINGS ───────────────────────────────────────
config.keys = {
	-- Ctrl+C: ada seleksi -> copy; tidak ada -> kirim SIGINT
	{
		key = "c",
		mods = "CTRL",
		action = wezterm.action_callback(function(window, pane)
			local sel = window:get_selection_text_for_pane(pane)
			if sel and sel ~= "" then
				window:perform_action(act.CopyTo("ClipboardAndPrimarySelection"), pane)
				window:perform_action(act.ClearSelection, pane)
			else
				window:perform_action(act.SendKey({ key = "c", mods = "CTRL" }), pane)
			end
		end),
	},

	-- Ctrl+V / Ctrl+Shift+V: paste dari clipboard
	{ key = "v", mods = "CTRL", action = act.PasteFrom("Clipboard") },
	{ key = "V", mods = "CTRL", action = act.PasteFrom("Clipboard") },

	-- Ctrl+C (uppercase) / Ctrl+Shift+C: copy eksplisit
	{ key = "C", mods = "CTRL", action = act.CopyTo("Clipboard") },

	-- Jalur klasik Windows-style
	{ key = "Insert", mods = "CTRL", action = act.CopyTo("Clipboard") },
	{ key = "Insert", mods = "SHIFT", action = act.PasteFrom("Clipboard") },

	-- Kirim Ctrl+V "asli" ke aplikasi remote (vim visual-block, bash quoted-insert)
	{ key = "v", mods = "CTRL|ALT", action = act.SendKey({ key = "v", mods = "CTRL" }) },

	-- Zoom font
	{ key = "+", mods = "CTRL", action = act.IncreaseFontSize },
	{ key = "=", mods = "CTRL", action = act.IncreaseFontSize },
	{ key = "-", mods = "CTRL", action = act.DecreaseFontSize },
	{ key = "0", mods = "CTRL", action = act.ResetFontSize },

	-- Fullscreen + reload config
	{ key = "Enter", mods = "ALT", action = act.ToggleFullScreen },
	{ key = "r", mods = "CTRL|SHIFT", action = act.ReloadConfiguration },
}

-- ── MOUSE ─────────────────────────────────────────────
config.mouse_bindings = {
	-- Klik kanan: copy kalau ada seleksi, kalau tidak paste
	{
		event = { Down = { streak = 1, button = "Right" } },
		mods = "NONE",
		action = wezterm.action_callback(function(window, pane)
			local sel = window:get_selection_text_for_pane(pane)
			if sel and sel ~= "" then
				window:perform_action(act.CopyTo("ClipboardAndPrimarySelection"), pane)
				window:perform_action(act.ClearSelection, pane)
			else
				window:perform_action(act.PasteFrom("Clipboard"), pane)
			end
		end),
	},

	-- Klik tengah: paste
	{
		event = { Down = { streak = 1, button = "Middle" } },
		mods = "NONE",
		action = act.PasteFrom("Clipboard"),
	},
}

return config
