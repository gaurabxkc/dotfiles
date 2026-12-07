----------------
----  MISC  ----
----------------

hl.config({
	misc = {
		force_default_wallpaper = 0, -- Set to 0 or 1 to disable the anime mascot wallpapers
		disable_hyprland_logo = true, -- If true disables the random hyprland logo / anime girl background. :(
		-- If the locker dies while locked, let a new one take the lock back
		-- (lock.sh falls back from the Quickshell lock to hyprlock). The
		-- session stays locked in between; without this it is stuck on
		-- Hyprland's "lockscreen died" screen until a TTY rescue.
		allow_session_lock_restore = true,
	},
	xwayland = {
		force_zero_scaling = true,
	},
})
