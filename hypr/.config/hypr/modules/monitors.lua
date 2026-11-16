------------------
---- MONITORS ----
------------------
--
-- See https://wiki.hypr.land/Configuring/Basics/Monitors/
--
-- Two layers, both Lua:
--
--   this file             the defaults, hand-edited and tracked in git
--   monitors.local.lua    per-machine overrides, written by desk-monitor
--                         (Displays menu: presets and scale), gitignored
--
-- The override file returns a list of the same tables hl.monitor() takes. Each
-- entry is merged field by field over the default for that output, so an entry
-- only has to name what it changes -- `{ output = "HDMI-A-1", scale = "1.5" }`
-- keeps the mode and position from below. Outputs it does not mention keep
-- their defaults untouched.
--
-- Delete monitors.local.lua to return to exactly what is written here.

-- Catch-all first, then the two known outputs.
local defaults = {
	{ output = "", mode = "preferred", position = "auto", scale = "auto" },
	{ output = "eDP-1", mode = "preferred", position = "auto", scale = "1.2" },
	{ output = "HDMI-A-1", mode = "highres", position = "auto", scale = "1" },
}

local LOCAL = os.getenv("HOME") .. "/.config/hypr/monitors.local.lua"

-- Returns the override list, or an empty one plus a reason when the file is
-- present but unusable. A missing file is the normal state, not a problem.
local function load_overrides()
	local f = io.open(LOCAL, "r")
	if not f then
		return {}
	end
	f:close()

	-- loadfile rather than require: require caches in package.loaded, and the
	-- whole point of this file is to be re-read on every `hyprctl reload`.
	local chunk, err = loadfile(LOCAL)
	if not chunk then
		return {}, err
	end
	local ok, result = pcall(chunk)
	if not ok then
		return {}, tostring(result)
	end
	if type(result) ~= "table" then
		return {}, "monitors.local.lua: must return a list of monitor tables"
	end
	return result
end

local overrides, problem = load_overrides()

local specs, by_output = {}, {}
for _, d in ipairs(defaults) do
	local spec = {}
	for k, v in pairs(d) do
		spec[k] = v
	end
	specs[#specs + 1] = spec
	by_output[spec.output] = spec
end

for i, o in ipairs(overrides) do
	if type(o) ~= "table" or type(o.output) ~= "string" or o.output == "" then
		problem = problem or ("monitors.local.lua: entry " .. i .. " has no output name")
	else
		local spec = by_output[o.output]
		if not spec then
			-- An output with no default of its own starts from the catch-all.
			spec = { mode = "preferred", position = "auto", scale = "auto" }
			specs[#specs + 1] = spec
			by_output[o.output] = spec
		end
		for k, v in pairs(o) do
			spec[k] = v
		end
	end
end

for _, spec in ipairs(specs) do
	if spec.disabled then
		hl.monitor({ output = spec.output, disabled = true })
	else
		hl.monitor(spec)
	end
end

if problem then
	hl.notification.create({
		text = problem,
		timeout = 10000,
		color = "rgb(ff8800)",
	})
end
