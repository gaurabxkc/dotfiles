-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------
--
-- Two homes, one rule each:
--
--   environment.d/  shared by every session   (edit -> hyprctl reload)
--   env.lua         Hyprland-only             (edit -> hyprctl reload)
--
-- Both need affected apps restarted afterwards: a process only ever sees the
-- environment it was spawned with.
--
-- The toolkit backends (GDK_BACKEND, QT_QPA_PLATFORM, SDL_VIDEODRIVER,
-- CLUTTER_BACKEND), the Qt scaling/theme group, the browser/Electron hints and
-- the cursor theme all live in ~/.config/environment.d/wayland-toolkit.conf so
-- that the hyprland and sway sessions share one copy. This file used to
-- duplicate all ~15 of them; it no longer does.
--
-- The catch, and the reason for load_environment_d() below: environment.d is a
-- systemd --user feature, and `ly` execs Hyprland directly rather than through
-- uwsm, so no part of this session is a child of the user manager. The user
-- manager parses the file and holds the variables -- `systemctl --user
-- show-environment` lists them -- but nothing hands them to Hyprland, so every
-- client launched here missed all 13. That is how the cursor silently grew:
-- XCURSOR_SIZE went unset and each toolkit fell back to its built-in 24.
--
-- So Hyprland reads the file itself. environment.d stays the single source of
-- truth, and it now works under both a systemd session and ly's bare exec.

-- Parse systemd's environment.d format: KEY=VALUE, # and ; comments, optional
-- surrounding quotes, $VAR / ${VAR} expansion against what is already set.
local function load_environment_d()
	local dir = os.getenv("HOME") .. "/.config/environment.d"
	local ls = io.popen("ls -1 '" .. dir .. "'/*.conf 2>/dev/null")
	if not ls then
		return 0, { "could not list " .. dir }
	end

	local seen, count, problems = {}, 0, {}

	for path in ls:lines() do
		local f = io.open(path, "r")
		if not f then
			problems[#problems + 1] = "unreadable: " .. path
		else
			local lineno = 0
			for line in f:lines() do
				lineno = lineno + 1
				local trimmed = line:match("^%s*(.-)%s*$")
				if trimmed ~= "" and not trimmed:match("^[#;]") then
					local key, value = trimmed:match("^([A-Za-z_][A-Za-z0-9_]*)%s*=%s*(.*)$")
					if not key then
						problems[#problems + 1] =
							path:match("[^/]+$") .. ":" .. lineno .. ": not KEY=VALUE"
					else
						-- Strip one layer of matching quotes.
						local quoted = value:match('^"(.*)"$') or value:match("^'(.*)'$")
						value = quoted or value

						-- Expand against earlier entries, then the live
						-- environment; an unset reference becomes empty, which
						-- is what systemd does too.
						value = value:gsub("%${([A-Za-z_][A-Za-z0-9_]*)}", function(name)
							return seen[name] or os.getenv(name) or ""
						end)
						value = value:gsub("%$([A-Za-z_][A-Za-z0-9_]*)", function(name)
							return seen[name] or os.getenv(name) or ""
						end)

						-- Later files win, matching systemd's lexical ordering.
						seen[key] = value
						hl.env(key, value)
						count = count + 1
					end
				end
			end
			f:close()
		end
	end

	ls:close()
	return count, problems
end

local loaded, problems = load_environment_d()

-- Fail loudly. A silent miss here is exactly the bug this function exists to
-- fix, and it would surface much later as a toolkit quietly using its default.
if loaded == 0 or #problems > 0 then
	local msg = "environment.d: loaded " .. loaded .. " vars"
	if #problems > 0 then
		msg = msg .. "; " .. table.concat(problems, "; ")
	end
	hl.notification.create({ text = msg, timeout = 10000, color = "rgb(ff8800)" })
end

-- Session identity. Deliberately NOT in environment.d: hyprland and sway need
-- different values, so each session supplies its own.
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")

-- Hyprland's own cursor implementation, which has no environment.d equivalent.
-- Keep it equal to XCURSOR_SIZE over there: hyprcursor draws the cursor over
-- Hyprland's surfaces, XCursor covers every client that predates it.
hl.env("HYPRCURSOR_SIZE", "16")
