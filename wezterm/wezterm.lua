local wezterm = require("wezterm")
local config = wezterm.config_builder()

-- The apt build of wezterm (20240203) has an old Wayland client that crashes
-- on newer Mutter with "Error while flushing display: Broken pipe".
-- Run under XWayland instead until a newer wezterm is installed.
config.enable_wayland = false

-- terminfo entry (in ~/.terminfo) that adds colored undercurl (Smulx/Setulc)
-- to xterm-256color, so nvim diagnostics squiggles show their real colors
config.term = "xterm-256color-ul"

-- appearance
config.color_scheme = "rose-pine"
config.font = wezterm.font("Cascadia Code", { weight = "Regular" })
config.font_size = 14.0
config.line_height = 1.2
config.harfbuzz_features = { "calt=1", "clig=1", "liga=1" }
config.freetype_load_target = "Light"
config.freetype_render_target = "HorizontalLcd"
config.allow_square_glyphs_to_overflow_width = "Never"
config.custom_block_glyphs = false
config.unicode_version = 9

-- override blue with warm orange
config.colors = {
  ansi = {
    "#191724", -- black
    "#eb6f92", -- red
    "#3daa5c", -- green (rose-pine has no true green; picked to read as actual green)
    "#f6c177", -- yellow
    "#ea9d34", -- orange (was blue)
    "#c4a7e7", -- magenta
    "#ebbcba", -- cyan
    "#e0def4", -- white
  },
  brights = {
    "#26233a", -- bright black
    "#eb6f92", -- bright red
    "#4fc76c", -- bright green
    "#f6c177", -- bright yellow
    "#f4b460", -- bright orange (was bright blue)
    "#c4a7e7", -- bright magenta
    "#ebbcba", -- bright cyan
    "#e0def4", -- bright white
  },
  selection_fg = "#191724",
  selection_bg = "#ea9d34",
}

-- window
config.window_padding = { left = 8, right = 8, top = 8, bottom = 8 }
config.window_background_opacity = 0.85




-- keybinds
config.keys = {
  { key = "c",          mods = "CTRL|SHIFT", action = wezterm.action.SpawnTab("CurrentPaneDomain") },
  { key = "p",          mods = "CTRL|SHIFT", action = wezterm.action_callback(function(_, pane)
    pane:move_to_new_tab()
  end) },
  { key = "{",          mods = "CTRL|SHIFT", action = wezterm.action.ActivateTabRelative(-1) },
  { key = "}",          mods = "CTRL|SHIFT", action = wezterm.action.ActivateTabRelative(1) },
  { key = "UpArrow",    mods = "CTRL|SHIFT", action = wezterm.action.ActivatePaneDirection("Up") },
  { key = "DownArrow",  mods = "CTRL|SHIFT", action = wezterm.action.ActivatePaneDirection("Down") },
  { key = "LeftArrow",  mods = "CTRL|SHIFT", action = wezterm.action.ActivatePaneDirection("Left") },
  { key = "RightArrow", mods = "CTRL|SHIFT", action = wezterm.action.ActivatePaneDirection("Right") },
}

return config
