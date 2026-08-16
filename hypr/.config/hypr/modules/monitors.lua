------------------
---- MONITORS ----
------------------

-- See https://wiki.hypr.land/Configuring/Basics/Monitors/
hl.monitor({
	output = "",
	mode = "preferred",
	position = "auto",
	scale = "auto",
})

-- See https://wiki.hypr.land/Configuring/Basics/Monitors/
hl.monitor({
	output = "eDP-1",
	mode = "preferred",
	position = "auto",
	scale = "1.2",
})

-- hl.monitor({
-- 	output = "HDMI-A-1",
-- 	mode = "highres",
-- 	position = "auto",
-- 	scale = "1",
-- 	-- mirror = "eDP-1",
-- })

-- 1. Setup the monitor (without mirror)
hl.monitor({
	output = "HDMI-A-1",
	mode = "highres",
	-- mode = "highrrr",
	position = "auto",
	-- scale = "1.25",
	-- mirror = "eDP-1",
})

-- 2. Bind the workspace to the HDMI monitor
-- - hl.workspace_rule({
-- 	workspace = "6",
-- 	monitor = "HDMI-A-1",
-- })
