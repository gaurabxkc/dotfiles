-- catgoose's fork, not norcalli's: the original was last touched in April 2021
-- and its calls to the removed `vim.tbl_flatten` were the only thing still
-- printing a deprecation warning on startup.
--
-- The fork takes ONE table instead of setup(filetypes, options).
return {
	"catgoose/nvim-colorizer.lua",
	event = { "BufReadPre", "BufNewFile" },
	opts = {
		filetypes = { "*", "!vim" },
		options = {
			parsers = {
				css = true, -- preset: every hex form, rgb(), hsl(), oklch(), css vars
				names = { enable = false }, -- but not bare words like "red"
			},
			display = { mode = "background" },
		},
	},
}
