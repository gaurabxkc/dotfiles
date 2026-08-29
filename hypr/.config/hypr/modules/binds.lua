--
---------------------
---- MY PROGRAMS ----
---------------------

-- Set programs that you use
local terminal = "ghostty"
local fileManager = "nemo"

-- Which shell owns the pickers. Same one-word selector autostart reads, for the
-- same reason: while the Quickshell migration is in flight, both stacks have to
-- keep working, and a keybind that opens nothing is worse than an old one.
--
-- Under "quickshell" these become ipc calls into the running shell. Under
-- anything else they stay exactly the rofi commands they have always been.
local function shell_is_quickshell()
	local f = io.open(os.getenv("HOME") .. "/.config/hypr/shell.conf")
	if not f then
		return false
	end
	local word = (f:read("l") or ""):match("%S+")
	f:close()
	return word == "quickshell"
end

local qs = shell_is_quickshell()
local function pick(quickshell_cmd, rofi_cmd)
	return qs and quickshell_cmd or rofi_cmd
end

local launcher = pick("qs -c shell ipc call launcher drun", "rofi -show drun -show-icons")
local runner = pick("qs -c shell ipc call launcher run", "rofi -show run")
local browser = "~/.config/hypr/scripts/launch_brave.sh"
local youtube = browser .. " --app=https://youtube.com"
-- local spotify = browser .. " --app=https://spotify.com"
-- --skip-update: never block launch on the (very slow) 171MB CDN download.
-- Update deliberately instead: spotify-launcher --no-exec --download-attempts 0
local spotify = "spotify-launcher --skip-update"
local gemini = browser .. " --app=https://gemini.google.com/u/1/app?pageId=none"
local discord = "vesktop"
local canva = browser .. " --app=https://canva.com"
local nightlight = "~/.config/hypr/scripts/nightlight.sh"
local themePicker = pick("qs -c shell ipc call menu open theme", "~/.config/theme/bin/theme-pick")
local wallpaperPicker = pick("qs -c shell ipc call menu open wallpaper", "~/.config/theme/bin/wall-pick")
local barPicker = pick("qs -c shell ipc call menu open bar", "~/.config/theme/bin/bar-pick")
local launcherPicker = pick("qs -c shell ipc call menu open launcher", "~/.config/theme/bin/launcher-pick")
local promptPicker = pick("qs -c shell ipc call menu open prompt", "~/.config/theme/bin/prompt-pick")
local panelPicker = pick("qs -c shell ipc call menu open panel", "~/.config/theme/bin/panel-pick")
-- desk-menu is the nested control menu; every entry below is the same script
-- reached by its path into the tree, so the menu and the keybinds can never
-- disagree about what an action does.
-- Only the ROOT menu. The five deep links below cannot be built by appending
-- to this -- `ipc call menu open` takes a single name, and the extra path words
-- were being ignored, which silently opened the root menu instead of jumping
-- where the key said. Each deep link names its own target.
local deskMenu = pick("qs -c shell ipc call menu open desk", "~/.config/desk/bin/desk-menu")
local powerMenu = pick("qs -c shell ipc call menu open power", "~/.config/hypr/scripts/powermenu.sh")
-- Screenshot Commands
local shot_full_clip = "grim - | wl-copy"
local shot_area_clip = 'grim -g "$(slurp)" - | wl-copy'
local shot_area_file = 'grim -g "$(slurp)" ~/Pictures/screenshot_$(date +%Y%m%d_%H%M%S).png'
local clip_hist = pick("qs -c shell ipc call launcher clip",
	"cliphist list | rofi -dmenu -display-columns 2 | cliphist decode | wl-copy ")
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
hl.bind(mainMod .. " + A", hl.dsp.exec_cmd(pick("qs -c shell ipc call panel toggle", "swaync-client -t -sw")))
--
--
--
-- NOTE: not SUPER+N -- that is the special:magic toggle below.
hl.bind(secondMod .. " + N", hl.dsp.exec_cmd(nightlight))
hl.bind(mainMod .. " + W", hl.dsp.exec_cmd(themePicker))
-- Same carousel one level down: the current theme's wallpapers, palette untouched.
hl.bind(secondMod .. " + W", hl.dsp.exec_cmd(wallpaperPicker))
-- Element pickers. Palette and wallpaper get W above because they are the two
-- everything else hangs off; each remaining element instead gets SUPER+CTRL and
-- its own initial, because W ran out of modifiers at four and there are more
-- elements coming. CTRL is used as a modifier nowhere else in this file, so the
-- whole family is free and stays mnemonic: B for bar, R for rofi, P for prompt,
-- N for the notification panel.
hl.bind(mainMod .. " + CTRL + B", hl.dsp.exec_cmd(barPicker))
hl.bind(mainMod .. " + CTRL + R", hl.dsp.exec_cmd(launcherPicker))
hl.bind(mainMod .. " + CTRL + P", hl.dsp.exec_cmd(promptPicker))
hl.bind(mainMod .. " + CTRL + N", hl.dsp.exec_cmd(panelPicker))

-- Control menu. SUPER+ALT+Space opens the root; the rest jump straight to a
-- leaf. SUPER+ALT is used throughout because SUPER and SUPER+SHIFT are both
-- crowded -- and note which combos are already taken: ALT+L locks, ALT+M exits,
-- ALT+F maximises, ALT+P is the presentation submap.
hl.bind(mainMod .. " + ALT + Space", hl.dsp.exec_cmd(deskMenu))
-- Fonts are the odd one out: a rofi list rather than a carousel, so it goes
-- through the menu -- and it keeps its long-standing SUPER+ALT+W rather than
-- joining the SUPER+CTRL family above.
hl.bind(mainMod .. " + ALT + W", hl.dsp.exec_cmd(
	pick("qs -c shell ipc call menu open font", deskMenu .. " style font")))
hl.bind(mainMod .. " + ALT + N", hl.dsp.exec_cmd(
	pick("qs -c shell ipc call menu open wifi", deskMenu .. " system wifi")))
hl.bind(mainMod .. " + ALT + B", hl.dsp.exec_cmd(
	pick("qs -c shell ipc call menu open bluetooth", deskMenu .. " system bluetooth")))
hl.bind(mainMod .. " + ALT + A", hl.dsp.exec_cmd(
	pick("qs -c shell ipc call menu open audio", deskMenu .. " system audio")))
hl.bind(mainMod .. " + ALT + D", hl.dsp.exec_cmd(
	pick("qs -c shell ipc call menu open displays", deskMenu .. " system displays")))
hl.bind(mainMod .. " + ALT + Q", hl.dsp.exec_cmd(powerMenu))
hl.bind(mainMod .. " + Space", hl.dsp.exec_cmd(launcher))
hl.bind(secondMod .. " + Space", hl.dsp.exec_cmd(runner))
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
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit")) -- dwindle only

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
--
-- No "switch:on:Lid Switch" bind here, deliberately.
--
-- logind already owns the lid (HandleLidSwitch=suspend in
-- /etc/systemd/logind.conf), and hypridle's before_sleep_cmd already runs
-- `loginctl lock-session` on the way into suspend. A bind here made that a
-- *second*, concurrent lock request for the same physical event: both landed
-- on hypridle's lock_cmd, both raced through lock.sh's guard before either had
-- exec'd, and two hyprlocks then fought over the one ext_session_lock_v1.
-- Hyprland grants the lock to one and sends `finished` to the other, which
-- aborts -- that is the hyprlock "crash screen" on lid open.
