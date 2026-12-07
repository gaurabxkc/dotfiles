---------------
---- TOUCH ----
---------------
--
-- Touchscreen, pen, rotation and tablet mode for the Yoga.
--
-- The hardware was never the problem. The kernel has always exposed
-- "Wacom HID 52C6 Finger" and "Wacom HID 52C6 Pen", and Hyprland has always
-- listed them under Touch: and Tablets: with no configuration whatsoever --
-- `hyprctl devices` said so before a line of this existed. Touch "not working"
-- meant something narrower: it worked only as a mouse that teleports. Tap was
-- click, drag was drag, and that was the whole feature set.
--
-- What was missing is the layer *around* the digitizer -- an on-screen
-- keyboard, rotation that follows the accelerometer, a reaction to the
-- fold-back switch, hit targets a fingertip can actually land on. Hyprland
-- ships none of it. This module is that layer.

-- Reused, not replaced, on purpose:
--
--     DeskTouch = DeskTouch or {}
--
-- Two things depend on it. `hyprctl eval` shares this same Lua state, so
-- desk-rotate calls DeskTouch.rotate() directly rather than keeping a second
-- copy of the apply logic in shell -- there is one rotate implementation, here.
-- And `hyprctl reload` re-executes this file, which happens far more often than
-- it looks: theme-set reloads Hyprland on *every* theme switch. A plain
-- `DeskTouch = {}` would drop the live orientation mid-session and snap a
-- portrait screen back to landscape for no visible reason.
DeskTouch = DeskTouch or {}

local PANEL = "eDP-1"

-- Runtime, not config: orientation should not survive a reboot. A fresh session
-- starts in landscape, which is what opening the lid means.
local STATE = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/desk-touch.state"

-- Last orientation the accelerometer reported, recorded by desk-rotate on every
-- reading even when it is not allowed to act on it. Without this, folding the
-- screen back while already holding the laptop in portrait would do nothing
-- until you tilted it *again* -- the daemon only ever sees changes, and the
-- change happened while rotation was disabled.
local ORIENT = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/desk-touch.orientation"

-- ------------------------------------------------------------------ state --

-- Three lines: orientation, posture, override.
--
--   0-3           the transform currently applied
--   laptop|tablet what the fold-back switch last said
--   auto|on|off   whether touch behaviour is allowed to act
--
-- The third line is the answer to "I don't want this on in keyboard mode".
-- "auto" is the default and means: follow the posture. Rotation and the
-- keyboard gesture do nothing at all with the lid open, and wake up when the
-- screen folds back -- which is how a Windows convertible behaves, and why
-- rotation lock is a thing there.
local function read_state()
	local f = io.open(STATE, "r")
	if not f then
		return 0, false, "auto"
	end
	local transform = tonumber(f:read("l") or "") or 0
	local tablet = (f:read("l") or "") == "tablet"
	local override = f:read("l") or "auto"
	local locked = (f:read("l") or "") == "locked"
	f:close()
	if override ~= "on" and override ~= "off" then
		override = "auto"
	end
	return transform, tablet, override, locked
end

-- A fourth line, "locked" or "free", is the rotation lock. Every caller that
-- predates it passes three arguments, so a nil `locked` keeps whatever the
-- file already says rather than quietly unlocking.
local function write_state(transform, tablet, override, locked)
	if locked == nil then
		locked = select(4, read_state())
	end
	local f = io.open(STATE, "w")
	if not f then
		return
	end
	f:write(tostring(transform), "\n", tablet and "tablet" or "laptop", "\n", override or "auto", "\n", locked and "locked" or "free", "\n")
	f:close()
end

-- Is touch behaviour allowed to act right now?
--
-- Only auto-rotation and the keyboard gesture ask this. The always-on settings
-- -- hide_on_touch, pinning the digitizers to eDP-1 -- are not gated: they cost
-- nothing with the lid open and turning them off would only make touch worse on
-- the occasions you do reach out and tap something.
function DeskTouch.enabled()
	local _, tablet, override = read_state()
	if override == "on" then
		return true
	end
	if override == "off" then
		return false
	end
	return tablet
end

-- desk-touch calls this. "auto" hands control back to the fold switch.
function DeskTouch.set_override(mode)
	if mode ~= "on" and mode ~= "off" and mode ~= "auto" then
		return
	end
	local transform, tablet = read_state()
	write_state(transform, tablet, mode)

	-- Turning it off should not leave the screen sideways with no way back:
	-- the daemon that would rotate it upright again is exactly what was just
	-- disabled.
	if not DeskTouch.enabled() and transform ~= 0 then
		DeskTouch.rotate(0)
	end

	-- The Quickshell bar sizes itself and its touch dock from the state file
	-- (Services/Tablet.qml). It watches the file, but signal 10 is what reaches
	-- it when the file did not exist yet for inotify to watch.
	hl.exec_cmd(os.getenv("HOME") .. "/.local/bin/desk-osk repaint")
end

-- ---------------------------------------------------------------- rotation --

-- Apply a transform to the panel *and* both digitizers, always together.
--
-- This is the whole reason rotation is usually broken on Linux. Rotating only
-- the monitor leaves libinput mapping touch in the panel's native landscape
-- coordinates: the picture turns, the touch grid does not, and every tap lands
-- somewhere else -- touch the left edge, click the top. It reads as "rotation
-- broke touch" when it is really two settings that must move as one.
--
-- Scale comes off the live monitor rather than being hardcoded or re-read out
-- of monitors.lua / monitors.local.lua. Reading hl.get_monitor().scale means
-- this cannot drift from whatever the panel is actually running at (1.2 today),
-- whichever of the two layers set it.
function DeskTouch.rotate(transform)
	transform = tonumber(transform) or 0
	transform = transform % 4

	local mon = hl.get_monitor(PANEL)
	local scale = mon and mon.scale or 1.2

	hl.monitor({
		output = PANEL,
		mode = "preferred",
		position = "auto",
		scale = tostring(scale),
		transform = transform,
	})

	hl.config({
		input = {
			touchdevice = { transform = transform, output = PANEL },
			tablet = { transform = transform, output = PANEL },
		},
	})

	local _, tablet, override = read_state()
	write_state(transform, tablet, override)
end

-- The gated entry point. desk-rotate calls THIS, never rotate() directly.
--
-- rotate() is the raw apply and always obeys -- that is what makes
-- `desk-touch off` able to straighten the screen on its way out, and what lets
-- the fold switch snap to the current orientation the instant it fires.
-- auto_rotate() is the one that asks permission first, so an accelerometer
-- reading with the lid open is simply dropped.
function DeskTouch.auto_rotate(transform)
	if not DeskTouch.enabled() or select(4, read_state()) then
		return
	end
	DeskTouch.rotate(transform)
end

-- Rotation lock: tablet mode stays on, the accelerometer is ignored. For
-- reading lying down, where every shift of the head turns the page sideways.
-- Unlocking catches up with the orientation the sensor last reported.
function DeskTouch.set_lock(on)
	local transform, tablet, override = read_state()
	write_state(transform, tablet, override, on and true or false)
	if not on and DeskTouch.enabled() then
		local f = io.open(ORIENT, "r")
		if f then
			local t = tonumber(f:read("l") or "")
			f:close()
			if t and t ~= transform then
				DeskTouch.rotate(t)
			end
		end
	end
	hl.exec_cmd(os.getenv("HOME") .. "/.local/bin/desk-osk repaint")
end

-- ------------------------------------------------------------ tablet mode --

-- Folding the screen back should also make everything bigger. At scale 1.2 a
-- 2px border is about a third of a millimetre of glass; a fingertip is ~9mm.
-- Borders and gaps are the resize handles, so in tablet mode they grow enough
-- to be grabbed, and the pointer stops idling on screen.
local TABLET_PROFILE = {
	general = {
		border_size = 6,
		gaps_in = 8,
		gaps_out = { top = 10, bottom = 12, left = 12, right = 12 },
	},
	cursor = { inactive_timeout = 2 },
}

-- Leaving tablet mode restores by reloading rather than by writing saved values
-- back.
--
-- The tempting version snapshots the old settings and restores them. It does
-- not survive contact: general.gaps_out is a *table* (top/bottom/left/right,
-- see decorations.lua), so a snapshot has to deep-copy and reconstruct it, and
-- the snapshot goes stale the moment theme-set reloads with different values.
-- `hyprctl reload` re-reads the committed config and is exactly right by
-- construction -- it is also already the normal apply mechanism here, which is
-- how desk-monitor writes monitors.local.lua and reloads.
--
-- No reload loop: reload re-executes this file, DeskTouch.restore() runs, and
-- with the state file now saying "laptop" it re-applies orientation only.
function DeskTouch.tablet(on)
	local transform, _, override = read_state()
	write_state(transform, on, override)

	-- Unfolding means you are back at the keyboard, and the keyboard only makes
	-- sense one way up. Without this, folding the laptop shut while in portrait
	-- would leave it in portrait as a laptop, with auto-rotation now disabled
	-- and therefore nothing left to correct it.
	if not on and transform ~= 0 then
		DeskTouch.rotate(0)
		transform = 0
	end

	if on then
		hl.config(TABLET_PROFILE)

		-- Locked means locked: folding back keeps the current orientation.
		local f = not select(4, read_state()) and io.open(ORIENT, "r")
		if f then
			local t = tonumber(f:read("l") or "")
			f:close()
			if t and t ~= transform then
				DeskTouch.rotate(t)
			end
		end
		hl.exec_cmd(os.getenv("HOME") .. "/.local/bin/desk-osk show")
	else
		hl.exec_cmd(os.getenv("HOME") .. "/.local/bin/desk-osk hide")
		hl.exec_cmd("hyprctl reload")
	end

	-- Wake the waybar button. custom/osk is "interval": "once", so without this
	-- it would keep rendering the mode it was started in -- absent for the whole
	-- session if waybar happened to start in laptop mode, which is every session.
	--
	-- Through desk-osk rather than the `pkill -RTMIN+10 waybar` this used to be,
	-- because that blanket signal also reached the OSK dismiss handle -- a
	-- second, one-button waybar that desk-osk raises with the keyboard a few
	-- milliseconds earlier on this very path. A waybar that young has not
	-- installed its realtime signal handlers yet, and their default disposition
	-- is terminate: folding in would put the keyboard up and shoot its own
	-- dismiss button. desk-osk's repaint() aims at the bar alone; see the
	-- comment there.
	hl.exec_cmd(os.getenv("HOME") .. "/.local/bin/desk-osk repaint")
end

-- Re-apply whatever the state file says. Called on start and after every
-- reload, which is what keeps a theme switch from quietly undoing rotation.
function DeskTouch.restore()
	local transform, tablet, override = read_state()

	-- Make sure the file exists, so Quickshell has something to watch from
	-- the start of the session rather than only after the first fold.
	local probe = io.open(STATE, "r")
	if probe then
		probe:close()
	else
		write_state(transform, tablet, override)
	end

	if transform ~= 0 and DeskTouch.enabled() then
		DeskTouch.rotate(transform)
	end
	if tablet then
		hl.config(TABLET_PROFILE)
	end
end

-- ------------------------------------------------------------ static input --

hl.config({
	input = {
		-- Pin both digitizers to the internal panel. Without an explicit output
		-- an absolute pointing device is mapped across the whole layout, so
		-- plugging in the HDMI monitor would stretch the touch grid over both
		-- and put every tap at roughly half its intended x.
		touchdevice = { output = PANEL },
		tablet = { output = PANEL },
	},

	cursor = {
		-- Does more for how touch *feels* than anything else here: the pointer
		-- stops trailing your finger around the screen and reappears when you
		-- go back to the trackpad.
		hide_on_touch = true,
	},

	gestures = {
		-- Enables the touchscreen as a source for workspace swipes. The
		-- existing three-finger gestures in input.lua were touchpad-only until
		-- this was set.
		workspace_swipe_touch = true,
	},
})

-- HL.GestureSpec has no input-source selector -- only fingers, direction,
-- action and friends -- so a gesture fires from the touchpad and the
-- touchscreen alike. That is why this is four fingers and not three: three is
-- already workspace switching and the music workspace over in input.lua, and
-- there is no way to say "touchscreen only" to keep them apart.
hl.gesture({
	fingers = 4,
	direction = "up",
	action = function()
		-- Gated, and this is the gesture that most needed it. Because
		-- HL.GestureSpec cannot select an input source, this fires from the
		-- TOUCHPAD as readily as from the screen -- so with the lid open a
		-- four-finger swipe while typing would throw an on-screen keyboard over
		-- the window for no reason anyone could explain.
		if not DeskTouch.enabled() then
			return
		end
		hl.exec_cmd(os.getenv("HOME") .. "/.local/bin/desk-osk")
	end,
})

-- ---------------------------------------------------------------- keybinds --

-- SUPER+ALT+K, not SUPER+K: SUPER+k is focus-up in binds.lua, and Hyprland does
-- not distinguish K from k.
hl.bind("SUPER + ALT + K", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/desk-osk"))

-- The fold-back switch. `locked = true` is the bindl of hyprlang: without it
-- these do not fire while the session is locked, and folding a locked laptop
-- into tablet mode is a completely ordinary thing to do.
hl.bind(
	"switch:on:Lenovo Yoga Tablet Mode Control switch",
	hl.dsp.exec_cmd("hyprctl eval 'DeskTouch.tablet(true)'"),
	{ locked = true }
)
hl.bind(
	"switch:off:Lenovo Yoga Tablet Mode Control switch",
	hl.dsp.exec_cmd("hyprctl eval 'DeskTouch.tablet(false)'"),
	{ locked = true }
)

-- ------------------------------------------------------------------ wiring --

hl.on("config.reloaded", function()
	DeskTouch.restore()
end)

hl.on("hyprland.start", function()
	DeskTouch.restore()
end)
