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

		-- No swaync here. It ships two D-Bus activation files
		-- (org.freedesktop.Notifications and org.erikreider.swaync.cc), both
		-- pointing at swaync.service, so the first request on either name starts
		-- the daemon -- waybar's own `swaync-client -swb` does exactly that at
		-- login. Exec'ing it here as well raced with that: this copy won the
		-- bus name, systemd's copy exited with "already running", Restart=
		-- on-failure retried it 5x and hit the start limit, leaving
		-- swaync.service permanently failed -- which waybar's
		-- systemd-failed-units module then reported as a red warning icon.
	end

	-- No hypridle here either. hypridle.service is WantedBy=graphical-session.target,
	-- so starting the session target below brings it up and PartOf= takes it down
	-- cleanly with the compositor. Exec'ing it here made this the second of four
	-- owners -- the other two being desk-power's pkill/setsid pair -- and left the
	-- process orphaned at logout, which is the failure hyprland-session.target was
	-- written to end.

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

	-- Bring the session target up, then the polkit agent.
	--
	-- systemd's graphical-session.target carries RefuseManualStart=yes, so a
	-- compositor cannot start it directly. hyprland-session.target (this repo's
	-- systemd package) BindsTo it and is the documented way in. Starting it is
	-- what finally binds every PartOf=graphical-session.target unit -- the polkit
	-- agent, the xdg portals -- to this compositor's lifetime, so the
	-- hyprland.shutdown hook at the bottom of this file can stop them *cleanly*
	-- rather than leaving them orphaned to abort. The target file carries the
	-- full account of what orphaning them cost.
	--
	-- import-environment has to come first: hyprpolkitagent declares
	-- ConditionEnvironment=WAYLAND_DISPLAY, and that is evaluated against the
	-- *user manager's* environment, not ours. Without the import the unit quietly
	-- no-ops as a failed condition and there is still no polkit agent.
	--
	-- The reset-failed is belt and braces, not the fix. The wiring above is the
	-- fix; but a genuinely unclean exit -- SIGKILL, a crash in the compositor
	-- itself -- can still strand the agent in start-limit-hit, and `start` is
	-- refused outright in that state. reset-failed costs nothing when healthy.
	hl.exec_cmd(table.concat({
		"systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE HYPRLAND_INSTANCE_SIGNATURE",
		"systemctl --user start hyprland-session.target",
		"systemctl --user reset-failed hyprpolkitagent.service",
		"systemctl --user start hyprpolkitagent.service",
	}, " ; "))
	-- hl.exec_cmd("hyprctl setcursor Bibata-Modern-Ice 20")
	hl.exec_cmd("udiskie")
	hl.exec_cmd("awww-daemon")

	-- The two clipboard watchers are cliphist-text.service and
	-- cliphist-image.service (this repo's systemd package), brought up with the
	-- session target above. Started from here they reparented to PID 1 and
	-- outlived the compositor.
end)

-- Take the session target down with the compositor.
--
-- This is the half that was missing, and the reason GUI password prompts went
-- silent. graphical-session.target is StopWhenUnneeded=yes, so stopping
-- hyprland-session.target is enough to bring it down too -- and every PartOf=
-- unit is then stopped while its Wayland display still exists. Nothing aborts,
-- so nothing burns through Restart=on-failure into its start limit, so the next
-- login still has a polkit agent.
hl.on("hyprland.shutdown", function()
	hl.exec_cmd("systemctl --user stop hyprland-session.target")
end)
