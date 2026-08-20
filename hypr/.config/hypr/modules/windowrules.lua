--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- See https://wiki.hypr.land/Configuring/Basics/Window-Rules/
-- and https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/

-- Example window rules that are useful

local suppressMaximizeRule = hl.window_rule({
	-- Ignore maximize requests from all apps. You'll probably like this.
	name = "suppress-maximize-events",
	match = { class = ".*" },

	suppress_event = "maximize",
})
-- suppressMaximizeRule:set_enabled(false)

hl.window_rule({
	-- Fix some dragging issues with XWayland
	name = "fix-xwayland-drags",
	match = {
		class = "^$",
		title = "^$",
		xwayland = true,
		float = true,
		fullscreen = false,
		pin = false,
	},

	no_focus = true,
})
hl.window_rule({
	name = "vesktop-transparency",
	match = { class = "vesktop" },

	opacity = 0.80, -- This sets both active and inactive opacity
})

hl.window_rule({
	name = "blue",
	match = { class = "blueman-manager" },
	float = true,
	size = { 1600, 450 },
})
hl.window_rule({
	name = "spotify-rules",
	match = { class = "^(spotify)$" },
	workspace = "special:music",
	float = true,
	size = { 1600, 450 },
	move = { "50", "50" },
	opacity = "1.0 0.8",
})

-- Drop-down terminal (SUPER+grave -> scripts/term-drop.sh). Matched on title,
-- not class: every Ghostty window shares com.mitchellh.ghostty, so only the
-- locked `--title=dropterm` tells this one apart.
--
-- `size` here only takes pixels -- a percentage string ("100% 45%", or
-- { "100%", "45%" }) is accepted silently and then ignored, leaving the window
-- at Ghostty's 800x600 default. So the full-width / top-45% geometry is worked
-- out from the monitor, in *logical* pixels (width/scale), with this laptop's
-- panel as the fallback for the case where the monitor is not up yet at load.
local dropW, dropH = 1600, 450
local dropMon = hl.get_monitor("eDP-1") or hl.get_active_monitor()
if dropMon then
	dropW = math.floor(dropMon.width / dropMon.scale)
	dropH = math.floor(dropMon.height / dropMon.scale * 0.45)
end

hl.window_rule({
	name = "dropdown-terminal",
	match = { class = "^(com\\.mitchellh\\.ghostty)$", title = "^(dropterm)$" },

	workspace = "special:term silent",
	float = true,
	size = { dropW, dropH },
	move = { "0", "0" },
})
