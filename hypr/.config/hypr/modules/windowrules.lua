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
	size = { 200, 500 },
})
hl.window_rule({
	name = "spotify-rules",
	match = { class = "^(spotify)$" },
	workspace = "special:music",
	float = true,
	size = { 1150, 730 },
	move = { "50", "50" },
	opacity = "1.0 0.8",
})
