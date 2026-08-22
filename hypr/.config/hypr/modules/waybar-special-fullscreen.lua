-------------------------------------------------
---- WAYBAR VS. FULLSCREEN IN SPECIAL WORKSPACES ----
-------------------------------------------------

-- Hyprland decides whether to hide `top` layer surfaces (waybar) by looking at
-- the monitor's REGULAR active workspace only -- it ignores the active special
-- workspace. So a genuinely fullscreen window in a special workspace still gets
-- painted under waybar, while the exact same window on a normal workspace
-- covers it. Verified on 0.56.2: identical window state, and the bar's
-- visibility flips purely on whether the *hidden* regular workspace happens to
-- have a fullscreen window.
--
-- There is no config option for this, so drive waybar directly. SIGUSR1 toggles
-- its visibility, and the monitor's reserved area tells us which state it is
-- actually in (waybar hidden => it drops its exclusive zone => nothing
-- reserved). Reading real state instead of tracking our own flag means this
-- stays correct across waybar restarts, e.g. from the theme picker.

-- Under Quickshell this module does nothing: Bar.qml reads the same state as a
-- property binding and sets its own visibility, so there is no bar to signal
-- and no layer namespace named "waybar" to probe. Kept only while waybar is
-- still a supported fallback; it goes with the waybar package at teardown.
local function shell_is_quickshell()
	local f = io.open(os.getenv("HOME") .. "/.config/hypr/shell.conf")
	if not f then
		return false
	end
	local word = (f:read("l") or ""):match("%S+")
	f:close()
	return word == "quickshell"
end

if shell_is_quickshell() then
	return
end


local TOGGLE_CMD = "pkill -SIGUSR1 waybar"
local FULLSCREEN = 2 -- fullscreen_mode: 0 = none, 1 = maximized, 2 = fullscreen
local SETTLE_MS = 150 -- give waybar time to act on the signal before re-checking

-- Only true fullscreen should hide the bar. Maximized is *defined* as "fill the
-- usable area", so it is supposed to sit below waybar -- leave that alone.
local function special_wants_bar_hidden()
	for _, m in ipairs(hl.get_monitors()) do
		local special = m.active_special_workspace
		if special and special.fullscreen_mode == FULLSCREEN then
			return true
		end
	end
	return false
end

local function waybar_is_hidden()
	for _, m in ipairs(hl.get_monitors()) do
		local reserved = m.reserved
		if reserved and (reserved.top or 0) > 0 then
			return false
		end
	end
	return true
end

local pending = false

local function sync()
	-- waybar not running (or still starting up): nothing to toggle
	if #hl.get_layers({ namespace = "waybar" }) == 0 then
		return
	end

	local want_hidden = special_wants_bar_hidden()
	if want_hidden == waybar_is_hidden() then
		pending = false
		return
	end

	-- One signal in flight at a time, otherwise a burst of events sends two
	-- toggles and they cancel out.
	if pending then
		return
	end
	pending = true
	hl.exec_cmd(TOGGLE_CMD)
	hl.timer(function()
		pending = false
		sync()
	end, { timeout = SETTLE_MS, type = "oneshot" })
end

for _, event in ipairs({
	"window.fullscreen", -- the main trigger
	"workspace.special_active", -- special workspace opened / closed
	"window.move_to_workspace", -- fullscreen window dragged in or out
	"window.close", -- closing it also closes the special workspace
	"workspace.active", -- regular workspace switch can drop the special one
	"monitor.focused",
	"layer.opened", -- waybar restarted (theme picker) -> re-apply
	"config.reloaded",
}) do
	hl.on(event, sync)
end

sync()
