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

-- Bluetooth manager: a floating device list, centered. Sized in *logical*
-- pixels like the dropdown terminal below -- the old 1600x450 was the full
-- logical width of eDP-1 (1920/1.2), so it spawned as a letterbox strip
-- pinned to the left edge instead of a window you could read.
hl.window_rule({
	name = "blueman-manager",
	match = { class = "^(blueman-manager)$" },

	float = true,
	size = { 820, 560 },
	center = true,
})
-- Strata's open/save dialog (it is the FileChooser portal backend). Tiled, it
-- took the whole workspace like a normal window; a dialog should float.
-- Logical pixels again: 1100x700 of the 1600x1000 logical panel.
hl.window_rule({
	name = "strata-file-chooser",
	match = { class = "^(io\\.github\\.lgse\\.Strata\\.FileChooser)$" },

	float = true,
	size = { 1100, 700 },
	center = true,
})
hl.window_rule({
	name = "spotify-rules",
	match = { class = "^(spotify)$" },
	workspace = "special:music",
	float = true,
	size = { 900, 400 },
	move = { "50", "150" },
	opacity = "1.0 0.8",
})

-- grbfy joins spotify on special:music (SUPER+M toggles it).
--
-- grbfy is the personal fork of cliamp in ~/Projects/grbfy, launched from
-- ~/.local/share/applications/grbfy.desktop.
--
-- Matched on a dedicated app_id, not a title: grbfy is a TUI, so it would
-- otherwise inherit com.mitchellh.ghostty like every other Ghostty window --
-- the same problem the dropdown terminal below has. That one locks
-- `--title=dropterm`, but grbfy animates the terminal title (the Winamp
-- marquee), and Ghostty's `title` option *forces* the title and swallows the
-- escape sequences that drive it. So the .desktop entry launches
-- `ghostty --class=com.mitchellh.ghostty-grbfy -e grbfy` instead,
-- which leaves the marquee intact.
--
-- Floated at a fixed size rather than left to tile or go fullscreen. grbfy
-- draws fixed-proportion Winamp chrome: at full width the progress rule and
-- volume bar stretch the whole monitor while the track list stays a narrow
-- column, which is what makes fullscreen look wrong. ~115 columns keeps them
-- in proportion.
--
-- Same logical-pixel arithmetic as the dropdown terminal: `size` takes only
-- pixels, and a percentage string is accepted silently and then ignored.
-- Measured on this panel at font-size 14 Iosevka: 80x16 cells = 787x466
-- logical px, i.e. ~9.8px per column and ~29px per row.
--
-- Parked top right rather than centred, inset from the edge so the window
-- underneath still reads. `center` would fight the placement, so it is gone and
-- the position is computed instead -- and like `size`, `move` takes only pixels.
-- The top inset is measured from the monitor's reserved strip (waybar's
-- exclusive zone) rather than a hardcoded bar height, so it stays correct if the
-- bar is resized or swapped for Quickshell; `center` was accounting for that on
-- its own before.
local grbfyW, grbfyH = 992, 740
local grbfyX, grbfyY = 560, 66
local grbfyMon = hl.get_monitor("eDP-1") or hl.get_active_monitor()
if grbfyMon then
	local logicalW = grbfyMon.width / grbfyMon.scale
	local logicalH = grbfyMon.height / grbfyMon.scale
	local barH = (grbfyMon.reserved and grbfyMon.reserved.top) or 0
	grbfyW = math.floor(logicalW * 0.62)
	grbfyH = math.floor(logicalH * 0.74)
	grbfyX = math.floor(logicalW - grbfyW - 48)
	grbfyY = barH + 24
end

hl.window_rule({
	name = "grbfy-rules",
	match = { class = "^(com\\.mitchellh\\.ghostty-grbfy)$" },
	workspace = "special:music",
	float = true,
	size = { grbfyW, grbfyH },
	move = { tostring(grbfyX), tostring(grbfyY) },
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

-- Reading a textbook is indistinguishable from being idle.
--
-- hypridle dims at 4:00 and locks at 5:00 (hypridle.conf). Reading a page of
-- Hibbeler takes longer than that, and reading generates no input at all --
-- so the screen would dim mid-paragraph and lock a minute later, every time.
-- Touch scrolling resets the timer, but only when you actually reach the
-- bottom of a page.
--
-- "fullscreen", NOT "focus". With focus the rule fires whenever zathura merely
-- has the keyboard, so a PDF left open on the desktop would hold the screen
-- awake indefinitely and quietly cancel the 5-minute lock -- which matters on a
-- laptop that unlocks by fingerprint in a library. Fullscreen is the state that
-- actually means "I am reading this right now", and leaving fullscreen hands
-- the normal idle timers straight back.
hl.window_rule({
	name = "zathura-no-idle-while-reading",
	match = { class = "^(org.pwmt.zathura)$" },
	idle_inhibit = "fullscreen",
})

-- Claude Code's sudo password dialog (~/.local/bin/zenity-askpass). It used to
-- open tiled on whatever workspace Claude's shell happened to start from, so
-- it was easy to miss. Pinned + floating means it shows on every workspace,
-- above everything, centered, and takes keyboard focus straight away.
hl.window_rule({
	name = "claude-sudo-askpass",
	match = { class = "^(zenity)$", title = "^(sudo password \\(Claude Code\\))$" },

	float = true,
	pin = true,
	center = true,
	stay_focused = true,
})
