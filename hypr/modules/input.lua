---------------
---- INPUT ----
---------------

hl.config({
	input = {
		kb_layout = "us",
		kb_variant = "",
		kb_model = "",
		kb_options = "",
		kb_rules = "",
		repeat_rate = 25,
		repeat_delay = 300,

		follow_mouse = 1,

		sensitivity = 1, -- -1.0 - 1.0, 0 means no modification.

		touchpad = {
			natural_scroll = true,

			scroll_factor = 0.2,
		},
	},
})

hl.gesture({
	fingers = 3,
	direction = "horizontal",
	action = "workspace",
})

hl.gesture({
	fingers = 3,
	direction = "up",
	-- mods = "SUPER",
	action = "special",
	workspace_name = "music",
	disable_inhibit = true,
})

hl.gesture({
	fingers = 3,
	direction = "down",
	-- mods = "SUPER",
	action = "special",
	workspace_name = "music",
	disable_inhibit = true,
})

--Touch
hl.device({
	name = "wacom-hid-52c6-finger",
	sensitivity = 0.8,
	-- enabled = false,
})

-- Trackpad
hl.device({
	name = "syna2ba6:00-06cb:ce78-touchpad",
	sensitivity = 0.8,
	-- enabled = false,
})

-- Example per-device config
-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Devices/ for more
hl.device({
	name = "epic-mouse-v1",
	sensitivity = 1,
})

hl.device({
	sensitivity = 1,
	name = "2.4g-mouse",
	scroll_factor = 3,
})

-- Bluetooth clicker: its next/prev buttons send XF86AudioNext/Prev, which are
-- already playerctl binds in binds.lua. Hyprland fires *every* matching bind,
-- so binding them globally made one press skip a track AND send an arrow key.
-- Instead they live in a submap that is off until you enter it.
--
--   SUPER+ALT+P  -> enter presentation mode (clicker drives slides)
--   Escape       -> back to normal
--
-- While the submap is active only the binds below are live; everything else
-- (workspace switching, volume, etc.) is inactive until you press Escape.
hl.define_submap("presentation", function()
	hl.bind("XF86AudioNext", hl.dsp.exec_cmd("wtype -k Right"), { locked = true })
	hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("wtype -k Left"), { locked = true })
	hl.bind("Escape", hl.dsp.submap("reset"))
	hl.bind("SUPER + ALT + P", hl.dsp.submap("reset"))
end)

hl.bind("SUPER + ALT + P", hl.dsp.submap("presentation"))

-- hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("ydotool key 106:1 106:0"), { locked = true })
--
-- -- 2. Double Tap -> Next / Previous Slide
-- hl.bind("XF86AudioNext", hl.dsp.exec_cmd("ydotool key 106:1 106:0"), { locked = true })
-- hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("ydotool key 105:1 105:0"), { locked = true })
