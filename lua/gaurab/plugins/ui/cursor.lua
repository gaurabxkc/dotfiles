-- Animated cursor trail. Requires a GPU-accelerated terminal (WezTerm, Kitty).
-- If the cursor looks glitchy, set enabled = false.
return {
	"sphamba/smear-cursor.nvim",
	opts = {
		-- enabled          = true,
		-- stiffness        = 0.8,
		-- trailing_stiffness       = 0.6,
		-- stiffness_insert_mode    = 0.7,
		-- trailing_stiffness_insert_mode = 0.7,
		-- damping              = 0.95,
		-- damping_insert_mode  = 0.95,
		-- distance_stop_animating = 0.5,
		stiffness = 0.9,
		trailing_stiffness = 0.55,
		stiffness_insert_mode = 0.85,
		trailing_stiffness_insert_mode = 0.8,
		damping = 0.97,
		damping_insert_mode = 0.97,
		time_interval = 7,
		cursor_color = "#0096b5",
		-- ✅ Required for WezTerm on Windows to render the cursor trail correctly
		legacy_computing_symbols_support = true,
		smear_between_buffers = true,
	},
}
