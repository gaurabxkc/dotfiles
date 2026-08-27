-------------------
---- AUTOSTART ----
-------------------
--
-- -- See https://wiki.hypr.land/Configuring/Basics/Autostart/
--
-- -- Autostart necessary processes (like notifications daemons, status bars, etc.)
-- -- Or execute your favorite apps at launch like this:
--

-- Which shell stack to start. One word in ~/.config/hypr/shell.conf (gitignored,
-- machine-local): "quickshell", or anything else for the waybar + swaync stack.
--
-- This is the rollback switch for the Quickshell migration. If the new shell
-- misbehaves, write "waybar" into that file and relogin -- no git revert, no
-- reinstall. Missing file means waybar, so a fresh clone boots the old stack.
local function shell_choice()
	local f = io.open(os.getenv("HOME") .. "/.config/hypr/shell.conf")
	if not f then
		return "waybar"
	end
	local word = (f:read("l") or ""):match("%S+")
	f:close()
	return word or "waybar"
end

hl.on("hyprland.start", function()
	if shell_choice() == "quickshell" then
		hl.exec_cmd("qs -c shell -d")

		-- No nm-applet or blueman-applet here. They existed only to put a
		-- network and a bluetooth icon in waybar's tray; Quickshell talks to
		-- NetworkManager and BlueZ directly, so the applets would be two extra
		-- processes contributing two duplicate tray items.
	else
		hl.exec_cmd("nm-applet")
		hl.exec_cmd("blueman-applet")
		hl.exec_cmd("waybar")
		hl.exec_cmd("swaync")
	end

	hl.exec_cmd("hypridle")

	-- Lock at login by calling lock.sh, not hyprlock, and not `loginctl
	-- lock-session`.
	--
	-- Not hyprlock: that bypassed lock.sh's single-instance guard entirely, so
	-- a login coinciding with any other lock trigger could start a second
	-- hyprlock and crash one of them.
	--
	-- Not `loginctl lock-session` either, though that is the right call
	-- everywhere else: it only asks logind to emit a Lock signal, and hypridle
	-- (started just above) has usually not finished registering its D-Bus
	-- handler yet. The signal lands with nobody listening and the session
	-- simply never locks. Calling the script directly does not depend on
	-- hypridle being up, and still takes the flock, so it cannot double-start.
	hl.exec_cmd(os.getenv("HOME") .. "/.config/hypr/scripts/lock.sh")

	-- reset-failed before start, not just start.
	--
	-- hyprpolkitagent is PartOf=graphical-session.target, but nothing on this
	-- setup ever *starts* that target, so it is never stopped cleanly when a
	-- session ends -- its compositor vanishes, it aborts ("Failed to create
	-- wl_display"), and Restart=on-failure retries until StartLimitBurst (5 in
	-- 10s) is hit. It then sits in failed/start-limit-hit, where a plain `start`
	-- is refused, so the next login has no polkit agent at all and every GUI
	-- privilege prompt silently fails. Observed: 14 restarts in one boot.
	hl.exec_cmd("systemctl --user reset-failed hyprpolkitagent.service ; systemctl --user start hyprpolkitagent.service")
	-- hl.exec_cmd("hyprctl setcursor Bibata-Modern-Ice 20")
	hl.exec_cmd("udiskie")
	hl.exec_cmd("awww-daemon")

	hl.exec_cmd("wl-paste --type text --watch cliphist store")
	hl.exec_cmd("wl-paste --type image --watch cliphist store")
end)
