------------------
---- MONITORS ----
------------------
--
-- See https://wiki.hypr.land/Configuring/Basics/Monitors/
--
-- Two homes, and only one of them is hand-edited:
--
--   monitors.conf   written by nwg-displays (desk-monitor -> Arrange)
--   this file       the fallback, used when that file does not exist
--
-- nwg-displays is the only Wayland output-arranger that speaks Hyprland, and it
-- emits hyprlang -- `monitor=NAME,MODE,POSITION,SCALE` -- into
-- ~/.config/hypr/monitors.conf. This config is Lua and never sources hyprlang,
-- so nothing would read that file. Rather than give up drag-to-arrange, parse
-- it here into hl.monitor() calls; same approach env.lua already takes with
-- environment.d, for the same reason (an external format this session cannot
-- otherwise consume).
--
-- Delete monitors.conf to fall back to the defaults at the bottom of this file.

-- Split "a,b,c" into trimmed fields. Hyprlang has no quoting or escaping in a
-- monitor line, so a plain comma split is exact rather than merely adequate.
local function split_fields(s)
	local fields = {}
	for part in (s .. ","):gmatch("([^,]*),") do
		fields[#fields + 1] = part:match("^%s*(.-)%s*$")
	end
	return fields
end

local function load_monitors_conf()
	local path = os.getenv("HOME") .. "/.config/hypr/monitors.conf"
	local f = io.open(path, "r")
	if not f then
		return 0, {}
	end

	local count, problems = 0, {}
	local lineno = 0

	for line in f:lines() do
		lineno = lineno + 1
		local trimmed = line:match("^%s*(.-)%s*$")
		if trimmed ~= "" and not trimmed:match("^#") then
			local body = trimmed:match("^monitor%s*=%s*(.*)$")
			if not body then
				problems[#problems + 1] = "monitors.conf:" .. lineno .. ": not a monitor= line"
			else
				local fields = split_fields(body)
				local output = fields[1]
				if not output or output == "" then
					problems[#problems + 1] = "monitors.conf:" .. lineno .. ": no output name"
				elseif fields[2] == "disable" then
					-- hyprlang spells it "disable" in the mode slot; the Lua
					-- API spells it as a `disabled` boolean.
					hl.monitor({ output = output, disabled = true })
					count = count + 1
				else
					local spec = {
						output = output,
						mode = fields[2] ~= "" and fields[2] or "preferred",
						position = fields[3] ~= "" and fields[3] or "auto",
						scale = fields[4] ~= "" and fields[4] or "auto",
					}
					-- Anything past the fourth field comes in key,value pairs
					-- (transform,1 / mirror,eDP-1 / vrr,1 / bitdepth,10).
					local i = 5
					while fields[i] and fields[i] ~= "" do
						local key, value = fields[i], fields[i + 1]
						if key == "transform" or key == "vrr" or key == "bitdepth" then
							spec[key] = tonumber(value)
						elseif key == "mirror" then
							spec.mirror = value
						end
						i = i + 2
					end
					hl.monitor(spec)
					count = count + 1
				end
			end
		end
	end

	f:close()
	return count, problems
end

local loaded, problems = load_monitors_conf()

-- Surface parse errors, but stay quiet when the file simply is not there --
-- that is the normal state until nwg-displays is run for the first time.
if #problems > 0 then
	hl.notification.create({
		text = "monitors.conf: " .. table.concat(problems, "; "),
		timeout = 10000,
		color = "rgb(ff8800)",
	})
end

if loaded == 0 then
	-- Fallback defaults. Catch-all first, then the two known outputs.
	hl.monitor({
		output = "",
		mode = "preferred",
		position = "auto",
		scale = "auto",
	})

	hl.monitor({
		output = "eDP-1",
		mode = "preferred",
		position = "auto",
		scale = "1.2",
	})

	hl.monitor({
		output = "HDMI-A-1",
		mode = "highres",
		position = "auto",
	})
end
