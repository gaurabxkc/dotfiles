--
---------------------
---- MY PROGRAMS ----
---------------------

-- Set programs that you use
local terminal = "ghostty"
local fileManager = "~/.local/bin/strata"

-- The pickers are rofi and the desk menu, unconditionally.
--
-- There used to be a pick() helper here choosing between these and `qs ipc`
-- calls, driven by a one-word ~/.config/hypr/shell.conf that autostart.lua,
-- waybar-special-fullscreen.lua, Shell.qml and theme-set each parsed with their
-- own copy of the same six lines. That switch is gone: waybar is the shell, and
-- quickshell/ is kept as dormant code rather than a runtime option. See
-- docs/19.

-- The launcher, run prompt, control centre and Appearance carousel are bound
-- to the Quickshell shell's global shortcuts (Bar/Shortcuts.qml) below, as
-- hl.dsp.global("quickshell:<name>"): a keypress goes straight to the running
-- shell instead of starting a `qs ipc call` process first (~80ms). These
-- command strings are what to bind instead to go back to rofi and the GTK
-- pickers.
-- The launcher and run prompt are the Quickshell picker's (stage 5, docs/21).
-- Back to rofi: "rofi -show drun -show-icons" and "rofi -show run".
local launcher = "qs -c shell ipc call picker drun"
local runner = "qs -c shell ipc call picker run"
local browser = "brave"
local youtube = browser .. " --app=https://youtube.com"
-- local spotify = browser .. " --app=https://spotify.com"
-- --skip-update: never block launch on the (very slow) 171MB CDN download.
-- Update deliberately instead: spotify-launcher --no-exec --download-attempts 0
local spotify = "spotify-launcher --skip-update"
local gemini = browser .. " --app=https://gemini.google.com/app"
local discord = "vesktop"
local canva = browser .. " --app=https://canva.com"
local nightlight = "~/.config/hypr/scripts/nightlight.sh"
-- Theme, wallpaper, prompt and panel are tabs of the Quickshell shell's
-- Appearance carousel; the GTK pickers run instead whenever the shell does not
-- answer.
local themePicker = "qs -c shell ipc call gallery themes || ~/.config/theme/bin/theme-pick"
local wallpaperPicker = "qs -c shell ipc call gallery wallpapers || ~/.config/theme/bin/wall-pick"
local barPicker = "~/.config/theme/bin/bar-pick"
local launcherPicker = "~/.config/theme/bin/launcher-pick"
local promptPicker = "qs -c shell ipc call gallery prompts || ~/.config/theme/bin/prompt-pick"
local panelPicker = "qs -c shell ipc call gallery panels || ~/.config/theme/bin/panel-pick"
-- desk-menu is the nested control menu; every entry below is the same script
-- reached by its path into the tree, so the menu and the keybinds can never
-- disagree about what an action does.
local deskMenu = "~/.config/desk/bin/desk-menu"
local powerMenu = "~/.config/hypr/scripts/powermenu.sh"
-- Screenshot Commands
local shot_full_clip = "grim - | wl-copy"
local shot_area_clip = 'grim -g "$(slurp)" - | wl-copy'
local shot_area_file = 'grim -g "$(slurp)" ~/Pictures/screenshot_$(date +%Y%m%d_%H%M%S).png'
-- Image entries get a real thumbnail instead of the "[[ binary data ]]"
-- placeholder; see the script for why it can't just be another one-liner.
local clip_hist = "~/.config/hypr/scripts/clip-picker.sh"
---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER" -- Sets "Windows" key as main modifier
local secondMod = "SUPER + SHIFT"

-- Example binds, see https://wiki.hypr.land/Configuring/Basics/Binds/ for more

-- Opening a new window
hl.bind(mainMod .. " + T", hl.dsp.exec_cmd(terminal))

--Closing the window
hl.bind(mainMod .. " + Q", hl.dsp.window.close())

-- closeWindowBind:set_enabled(false)
hl.bind(
	secondMod .. " + ALT" .. " + M",
	hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'")
)

--Taking Screenshots
hl.bind(secondMod .. " + P", hl.dsp.exec_cmd(shot_area_file))
hl.bind(mainMod .. "+ Print", hl.dsp.exec_cmd(shot_area_clip))
hl.bind("" .. "Print", hl.dsp.exec_cmd(shot_full_clip))

--Opening the apps
hl.bind(mainMod .. " + F", hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + B", hl.dsp.exec_cmd(browser))
hl.bind(mainMod .. " + Y", hl.dsp.exec_cmd(youtube))
hl.bind(mainMod .. " + S", hl.dsp.exec_cmd(spotify))
hl.bind(mainMod .. " + G", hl.dsp.exec_cmd(gemini))
hl.bind(mainMod .. " + C", hl.dsp.exec_cmd(canva))
hl.bind(mainMod .. " + D", hl.dsp.exec_cmd(discord))
-- The control centre is Quickshell's now (docs/21, stage 4).
hl.bind(mainMod .. " + A", hl.dsp.global("quickshell:panel"))
--
--
--
-- NOTE: not SUPER+N -- that is the special:magic toggle below.
hl.bind(secondMod .. " + N", hl.dsp.exec_cmd(nightlight))
hl.bind(mainMod .. " + W", hl.dsp.global("quickshell:themes"))
-- Same carousel one level down: the current theme's wallpapers, palette untouched.
hl.bind(secondMod .. " + W", hl.dsp.global("quickshell:wallpapers"))
-- Element pickers. Palette and wallpaper get W above because they are the two
-- everything else hangs off; each remaining element instead gets SUPER+CTRL and
-- its own initial, because W ran out of modifiers at four and there are more
-- elements coming. CTRL is used as a modifier nowhere else in this file, so the
-- whole family is free and stays mnemonic: B for bar, R for rofi, P for prompt,
-- N for the notification panel.
hl.bind(mainMod .. " + CTRL + B", hl.dsp.exec_cmd(barPicker))
hl.bind(mainMod .. " + CTRL + R", hl.dsp.exec_cmd(launcherPicker))
hl.bind(mainMod .. " + CTRL + P", hl.dsp.global("quickshell:prompts"))
hl.bind(mainMod .. " + CTRL + N", hl.dsp.global("quickshell:panels"))

-- Control menu. SUPER+ALT+Space opens the root; the rest jump straight to a
-- leaf. SUPER+ALT is used throughout because SUPER and SUPER+SHIFT are both
-- crowded -- and note which combos are already taken: ALT+L locks, ALT+M exits,
-- ALT+F maximises, ALT+P is the presentation submap.
hl.bind(mainMod .. " + ALT + Space", hl.dsp.exec_cmd(deskMenu))
-- Fonts are the odd one out: a rofi list rather than a carousel, so it goes
-- through the menu -- and it keeps its long-standing SUPER+ALT+W rather than
-- joining the SUPER+CTRL family above.
hl.bind(mainMod .. " + ALT + W", hl.dsp.exec_cmd(deskMenu .. " style font"))
hl.bind(mainMod .. " + ALT + N", hl.dsp.exec_cmd(deskMenu .. " system wifi"))
hl.bind(mainMod .. " + ALT + B", hl.dsp.exec_cmd(deskMenu .. " system bluetooth"))
hl.bind(mainMod .. " + ALT + A", hl.dsp.exec_cmd(deskMenu .. " system audio"))
hl.bind(mainMod .. " + ALT + D", hl.dsp.exec_cmd(deskMenu .. " system displays"))
hl.bind(mainMod .. " + ALT + Q", hl.dsp.exec_cmd(powerMenu))
hl.bind(mainMod .. " + Space", hl.dsp.global("quickshell:launcher"))
-- The overview: workspaces and live windows (also the bottom-edge swipe in
-- tablet mode).
hl.bind(mainMod .. " + Tab", hl.dsp.global("quickshell:overview"))
hl.bind(secondMod .. " + Space", hl.dsp.global("quickshell:runner"))
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())

-- Clipboard History
hl.bind(mainMod .. " + V", hl.dsp.exec_cmd(clip_hist))

--Hyprlock

-- NOTE: not SUPER+SHIFT+L -- "L" and "l" are the same key, and SUPER+SHIFT+l
-- is move-window-right in the h/j/k/l group below.
-- Via loginctl, not `hyprlock` directly: hypridle owns lock_cmd (which rolls
-- the wallpaper before launching hyprlock) and only ever sees a lock through
-- logind's Lock signal. Calling hyprlock here bypassed that -- and also meant
-- on_lock_cmd never fired, so the mic stayed live and media kept playing.
hl.bind(mainMod .. " + ALT + L", hl.dsp.exec_cmd("loginctl lock-session"))
hl.bind(mainMod .. " + ALT + J", hl.dsp.layout("togglesplit")) -- dwindle only; moved off SUPER+J, which collides with focus-down below

-- Move focus with mainMod + arrow keys
hl.bind(mainMod .. " + h", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + l", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + k", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + j", hl.dsp.focus({ direction = "down" }))

-- Move the windows
hl.bind(secondMod .. " + h", hl.dsp.window.move({ direction = "left" }))
hl.bind(secondMod .. " + l", hl.dsp.window.move({ direction = "right" }))
hl.bind(secondMod .. " + k", hl.dsp.window.move({ direction = "up" }))
hl.bind(secondMod .. " + j", hl.dsp.window.move({ direction = "down" }))

hl.bind(secondMod .. " + T", hl.dsp.window.float({ action = "toggle" }))
hl.bind(secondMod .. " + F", hl.dsp.window.fullscreen({ action = "toggle" }))
-- NOTE: keep this off SUPER+SHIFT+M -- that combo is already the
-- "move window to special:music" bind below, and Hyprland fires *both*.
hl.bind(mainMod .. " + ALT + F", hl.dsp.window.fullscreen({ mode = "maximized" }))

-- "Fake" fullscreen: internal = 0 leaves the window tiled exactly where it is,
-- client = 2 lies to the app and tells it it *is* fullscreen. A YouTube tab or
-- mpv then expands the video to fill the window rather than the monitor, so the
-- bar and the rest of the tiling stay visible. This is the one to hit when you
-- want a video "fullscreen in the tab", not fullscreen on the screen.
hl.bind(
	mainMod .. " + ALT + SHIFT + F",
	hl.dsp.window.fullscreen_state({ internal = 0, client = 2, action = "toggle" })
)

-- Switch workspaces with mainMod + [0-9]
-- Move active window to a workspace with mainMod + SHIFT + [0-9]
for i = 1, 10 do
	local key = i % 10 -- 10 maps to key 0
	hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i }))
	hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Example special workspace (scratchpad)
hl.bind(mainMod .. " + N", hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + M", hl.dsp.workspace.toggle_special("music"))
hl.bind(mainMod .. " + O", hl.dsp.workspace.toggle_special("scratchpad"))

-- Drop-down terminal on special:term. Not a plain toggle_special: the script
-- spawns the Ghostty window first if it is not around (you closed it, or this
-- is the first press since login), so the workspace is never revealed empty.
-- Ghostty's own quick terminal cannot be reached from here -- see the script.
hl.bind(mainMod .. " + grave", hl.dsp.exec_cmd("~/.config/hypr/scripts/term-drop.sh"))

-- grbfy (the music player on special:music). Also not a plain toggle_special:
-- the script launches the player if it is not running, and focuses it rather
-- than toggling the workspace back off when Spotify happens to hold focus.
-- Launching twice is what the script mainly exists to prevent -- two players
-- would fight over the audio device, the MPRIS name and the IPC socket.
hl.bind(secondMod .. " + G", hl.dsp.exec_cmd("~/.config/hypr/scripts/grbfy-toggle.sh"))

hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))
hl.bind(mainMod .. " + SHIFT + M", hl.dsp.window.move({ workspace = "special:music" }))
hl.bind(mainMod .. " + SHIFT + O", hl.dsp.window.move({ workspace = "special:scratchpad" }))

-- Scroll through existing workspaces with mainMod + scroll
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mainMod + LMB/RMB and dragging
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Laptop multimedia keys for volume and LCD brightness. osd.sh both applies
-- the change and pops the swaync toast showing the new level.
hl.bind(
	"XF86AudioRaiseVolume",
	hl.dsp.exec_cmd("~/.config/hypr/scripts/osd.sh volume up"),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86AudioLowerVolume",
	hl.dsp.exec_cmd("~/.config/hypr/scripts/osd.sh volume down"),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86AudioMute",
	hl.dsp.exec_cmd("~/.config/hypr/scripts/osd.sh volume mute-toggle"),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86AudioMicMute",
	hl.dsp.exec_cmd("~/.config/hypr/scripts/osd.sh mic mute-toggle"),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86MonBrightnessUp",
	hl.dsp.exec_cmd("~/.config/hypr/scripts/osd.sh brightness up"),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86MonBrightnessDown",
	hl.dsp.exec_cmd("~/.config/hypr/scripts/osd.sh brightness down"),
	{ locked = true, repeating = true }
)

-- Requires playerctl
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })

-- ------------------------------------------------------------- lid switch --
-- Lock the instant the lid closes, from the compositor, instead of waiting for
-- logind's suspend path (before_sleep_cmd -> loginctl lock-session). That
-- path is skipped for 30s after every resume (logind HoldoffTimeoutSec) and
-- races the suspend itself, which showed the old desktop on lid open.
-- logind still owns suspend; lock.sh's flock makes the second lock request
-- from hypridle a no-op. Screen goes off 1s later (after hyprlock has drawn)
-- so the panel is not lit behind a closed lid during the holdoff window --
-- but only if the lid is STILL closed: a close-open inside that second
-- otherwise ran dpms off after the open bind's dpms on (black screen).
-- `locked = true` so the open bind still wakes the screen on the lock screen.
--
-- History: a lid bind was removed in 8d2b784 (2026-08-27) because two
-- concurrent lock requests both passed lock.sh's old check-then-act guard and
-- two hyprlocks fought over ext_session_lock_v1 (the "crash screen"). Safe
-- again since 5c9c2e6: lock.sh's guard is an atomic flock held for hyprlock's
-- whole life, and the loser exits 0 without killing anything.
hl.bind(
	"switch:on:Lid Switch",
	hl.dsp.exec_cmd([[sh -c '~/.config/hypr/scripts/lock.sh & sleep 1; grep -q closed /proc/acpi/button/lid/*/state && hyprctl dispatch "hl.dsp.dpms({action = \"off\"})"']]),
	{ locked = true }
)
hl.bind(
	"switch:off:Lid Switch",
	hl.dsp.exec_cmd([[hyprctl dispatch 'hl.dsp.dpms({action = "on"})']]),
	{ locked = true }
)
