local wezterm = require("wezterm")
local config = wezterm.config_builder()
local act = wezterm.action -- Shorten this for easier typing

-- FIXED: Added "config." prefix so Lua recognizes this setting
config.enable_wayland = false

-- 1. APPEARANCE
-- The colour scheme is owned by `theme-set`, which writes the active scheme
-- name into theme.txt. Falls back to Catppuccin Mocha if the file is missing.
local function active_color_scheme()
  local path = os.getenv("HOME") .. "/.config/wezterm/theme.txt"
  local f = io.open(path, "r")
  if not f then
    return "Catppuccin Mocha"
  end
  local name = f:read("*l")
  f:close()
  -- guard against an empty or whitespace-only file
  if not name or name:match("^%s*$") then
    return "Catppuccin Mocha"
  end
  return (name:gsub("^%s+", ""):gsub("%s+$", ""))
end

-- Custom colour schemes for palettes not shipped in WezTerm's built-ins.
-- Defining them here means theme.txt can name them like any built-in.
config.color_schemes = {
  ["Osaka Jade"] = {
    background = "#111c18",
    foreground = "#C1C497",
    cursor_bg = "#F7E8B2",
    cursor_border = "#F7E8B2",
    cursor_fg = "#111c18",
    selection_bg = "#32473B",
    selection_fg = "#C1C497",
    ansi = { "#111c18", "#FF5345", "#549e6a", "#459451", "#509475", "#D2689C", "#2DD5B7", "#C1C497" },
    brights = { "#53685B", "#db9f9c", "#63b07a", "#E5C736", "#ACD4CF", "#75bbb3", "#8CD3CB", "#F7E8B2" },
  },
  -- Greys where the palette has no hue; slots 1 and 3 keep real (desaturated)
  -- red and yellow, because alerts are the one thing this theme lets through.
  ["Monochrome"] = {
    background = "#0d0d0d",
    foreground = "#b8b8b8",
    cursor_bg = "#e8e8e8",
    cursor_border = "#e8e8e8",
    cursor_fg = "#0d0d0d",
    selection_bg = "#2a2a2a",
    selection_fg = "#e8e8e8",
    ansi = { "#0d0d0d", "#a85a5a", "#8f8f8f", "#a89a5a", "#767676", "#b0b0b0", "#a5a5a5", "#b8b8b8" },
    brights = { "#4d4d4d", "#c47a7a", "#b4b4b4", "#c4b47a", "#9a9a9a", "#cfcfcf", "#c8c8c8", "#e8e8e8" },
  },
  ["Vesper"] = {
    background = "#101010",
    foreground = "#ffffff",
    cursor_bg = "#acb1ab",
    cursor_border = "#acb1ab",
    cursor_fg = "#101010",
    selection_bg = "#988049",
    selection_fg = "#b9beb8",
    ansi = { "#101010", "#f5a191", "#90b99f", "#e6b99d", "#aca1cf", "#e29eca", "#ea83a5", "#a0a0a0" },
    brights = { "#7e7e7e", "#ff8080", "#99ffe4", "#ffc799", "#b9aeda", "#ecaad6", "#f591b2", "#ffffff" },
  },
  ["Solarized Osaka"] = {
    background = "#001419",
    foreground = "#839496",
    cursor_bg = "#2aa198",
    cursor_border = "#2aa198",
    cursor_fg = "#001419",
    selection_bg = "#073642",
    selection_fg = "#eee8d5",
    ansi = { "#073642", "#dc322f", "#859900", "#b58900", "#268bd2", "#d33682", "#2aa198", "#eee8d5" },
    brights = { "#002b36", "#cb4b16", "#586e75", "#657b83", "#839496", "#6c71c4", "#93a1a1", "#fdf6e3" },
  },
  ["Matte Black"] = {
    background = "#121212",
    foreground = "#bebebe",
    cursor_bg = "#eaeaea",
    cursor_border = "#eaeaea",
    cursor_fg = "#121212",
    selection_bg = "#333333",
    selection_fg = "#eaeaea",
    ansi = { "#333333", "#d35f5f", "#ffc107", "#b91c1c", "#e68e0d", "#d35f5f", "#bebebe", "#bebebe" },
    brights = { "#8a8a8d", "#891c1c", "#ffc107", "#b90a0a", "#f59e0b", "#b91c1c", "#eaeaea", "#ffffff" },
  },
}

config.color_scheme = active_color_scheme()

-- 2. ONT (JetBrains Mono Nerd Font)
-- config.font = wezterm.font("SF Mono")
config.font = wezterm.font("JetBrainsMono Nerd Font Mono", { italic = false })
config.font_size = 13.8
config.line_height = 1.4
config.dpi = 96



-- 3. WINDOW LOOK (Minimalist)
config.window_decorations = "RESIZE"
-- config.window_background_opacity = 0.95
-- FIXED: Commented out Windows-specific setting to prevent errors
-- config.win32_system_backdrop = "Acrylic"

-- 4. TABS (Clean & Hidden)
config.hide_tab_bar_if_only_one_tab = true
config.use_fancy_tab_bar = false
config.tab_bar_at_bottom = true
config.enable_tab_bar = false

-- 5. PERFORMANCE
-- FIXED: Changed to OpenGL for Linux Intel fail-safe
config.front_end = "OpenGL"
config.max_fps = 120
-- 6. DEFAULT SHELL (Git Bash)
-- FIXED: Commented out Windows path. It will naturally use your default Linux shell (bash/zsh) now.
-- config.default_prog = { "C:/Program Files/Git/bin/bash.exe", "-l" }

-- 7. BEHAVIOR
config.window_close_confirmation = "NeverPrompt"
-- FIXED: Changed '08' to '8' (Lua throws a syntax error on '08')
config.window_padding = { left = 8, right = 1, top = 1, bottom = 0 }
config.warn_about_missing_glyphs = false
-- ==========================================================
-- 8. MULTIPLEXING SETUP (The "Vim-like" features)
-- ==========================================================
-- We set the "Leader" key to Ctrl + Space.
-- You press this FIRST, let go, and then press the command key.
config.leader = { key = "b", mods = "CTRL", timeout_milliseconds = 1000 }

config.keys = {
  -- === EXISTING SHORTCUTS (VS Code Style) ===
  { key = "v",   mods = "CTRL",   action = act.PasteFrom("Clipboard") },
  -- { key = "c", mods = "CTRL", action = act.CopyTo("ClipboardAndPrimarySelection") },
  { key = "t",   mods = "CTRL",   action = act.SpawnTab("CurrentPaneDomain") },
  { key = "q",   mods = "LEADER", action = act.CloseCurrentTab({ confirm = false }) },
  { key = "F11", mods = "NONE",   action = act.ToggleFullScreen },
  { key = "t",   mods = "ALT",    action = act.ShowTabNavigator },
  {
    key = "m",
    mods = "CTRL",
    action = wezterm.action_callback(function(window, pane)
      window:maximize()
    end),
  },

  -- === NEW MULTIPLEXING KEYS (Leader = Ctrl + Space) ===

  -- 1. SPLITS (Like Vim: v for vertical, s for horizontal/stacked)
  -- Press: Ctrl+Space -> v
  { key = "v",          mods = "LEADER",       action = act.SplitHorizontal({ domain = "CurrentPaneDomain" }) },
  -- Press: Ctrl+Space -> s
  { key = "s",          mods = "LEADER",       action = act.SplitVertical({ domain = "CurrentPaneDomain" }) },
  -- 2. NAVIGATION (Move between panes using h/j/k/l)
  -- Press: Ctrl+Space -> h/j/k/l
  { key = "h",          mods = "LEADER",       action = act.ActivatePaneDirection("Left") },
  { key = "l",          mods = "LEADER",       action = act.ActivatePaneDirection("Right") },
  { key = "k",          mods = "LEADER",       action = act.ActivatePaneDirection("Up") },
  { key = "j",          mods = "LEADER",       action = act.ActivatePaneDirection("Down") },

  -- 3. RESIZING (Shift + Arrows)
  -- Press: Ctrl+Space -> Shift+LeftArrow (to resize)
  { key = "LeftArrow",  mods = "LEADER|SHIFT", action = act.AdjustPaneSize({ "Left", 7 }) },
  { key = "RightArrow", mods = "LEADER|SHIFT", action = act.AdjustPaneSize({ "Right", 7 }) },
  { key = "UpArrow",    mods = "LEADER|SHIFT", action = act.AdjustPaneSize({ "Up", 7 }) },
  { key = "DownArrow",  mods = "LEADER|SHIFT", action = act.AdjustPaneSize({ "Down", 7 }) },

  -- 4. UTILITIES
  -- Close Pane: Ctrl+Space -> x
  { key = "x",          mods = "LEADER",       action = act.CloseCurrentPane({ confirm = false }) },
  -- Maximize Pane (Zoom): Ctrl+Space -> z
  { key = "z",          mods = "LEADER",       action = act.TogglePaneZoomState },

  -- 5. TAB NAVIGATION (Tmux style)
  -- Go to next tab: Leader -> n
  { key = "n",          mods = "LEADER",       action = act.ActivateTabRelative(1) },
  -- Go to previous tab: Leader -> p
  { key = "p",          mods = "LEADER",       action = act.ActivateTabRelative(-1) },

  -- Jump to specific tabs by number: Leader -> 1, 2, 3...
  { key = "1",          mods = "LEADER",       action = act.ActivateTab(0) },
  { key = "2",          mods = "LEADER",       action = act.ActivateTab(1) },
  { key = "3",          mods = "LEADER",       action = act.ActivateTab(2) },
  { key = "4",          mods = "LEADER",       action = act.ActivateTab(3) },
  { key = "5",          mods = "LEADER",       action = act.ActivateTab(4) },
}
return config
