-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------
--
-- Only what is specific to THIS session lives here.
--
-- Everything else -- the toolkit backends (GDK_BACKEND, QT_QPA_PLATFORM,
-- SDL_VIDEODRIVER, CLUTTER_BACKEND), the Qt scaling/theme group, the
-- browser/Electron hints, and the cursor theme -- is set once in
-- ~/.config/environment.d/wayland-toolkit.conf, which systemd --user reads at
-- login for BOTH the hyprland and sway sessions.
--
-- That file and this one used to set the same ~15 variables to the same values.
-- Harmless at runtime, but it meant changing a variable in one place appeared
-- to do nothing, because the other still set it. One home each now:
--
--   environment.d/  shared by every session   (edit -> log out and back in)
--   env.lua         Hyprland-only             (edit -> hyprctl reload, then
--                                              restart affected apps)

-- Session identity. Deliberately NOT in environment.d: hyprland and sway need
-- different values, so each session supplies its own.
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")

-- Hyprland's own cursor implementation. XCURSOR_THEME/XCURSOR_SIZE, which this
-- pairs with, come from environment.d.
hl.env("HYPRCURSOR_SIZE", "16")
