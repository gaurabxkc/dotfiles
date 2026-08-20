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
-- Deliberately NOT a full-width Quake bar: it is a float parked in the upper
-- left, inset from both edges so the window under it still reads as the thing
-- you were doing. `silent` keeps the window from dragging its workspace open
-- when it spawns.
--
-- `size` and `move` here only take pixels -- a percentage string ("55% 50%",
-- or { "55%", "50%" }) is accepted silently and then ignored, leaving the
-- window at Ghostty's 800x600 default. So the geometry is worked out from the
-- monitor in *logical* pixels (width/scale), with this laptop's panel as the
-- fallback for the case where the monitor is not up yet at load.
local dropW, dropH, dropX, dropY = 880, 500, 64, 64
local dropMon = hl.get_monitor("eDP-1") or hl.get_active_monitor()
if dropMon then
	local logicalW = dropMon.width / dropMon.scale
	local logicalH = dropMon.height / dropMon.scale
	dropW = math.floor(logicalW * 0.55)
	dropH = math.floor(logicalH * 0.5)
	dropX = math.floor(logicalW * 0.04)
	dropY = math.floor(logicalH * 0.06)
end

hl.window_rule({
	name = "dropdown-terminal",
	match = { class = "^(com\\.mitchellh\\.ghostty)$", title = "^(dropterm)$" },

	workspace = "special:term silent",
	float = true,
	size = { dropW, dropH },
	move = { tostring(dropX), tostring(dropY) },
})
