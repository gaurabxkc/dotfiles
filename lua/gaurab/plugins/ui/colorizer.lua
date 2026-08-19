-- catgoose's fork, not norcalli's: the original was last touched in April 2021
-- and its calls to the removed `vim.tbl_flatten` were the only thing still
-- printing a deprecation warning on startup.
--
-- The fork takes ONE table instead of setup(filetypes, options). The option
-- names below are the legacy ones and it still migrates them internally, so
-- the highlighting behaviour is unchanged.
return {
	"catgoose/nvim-colorizer.lua",
	event = { "BufReadPre", "BufNewFile" },
	opts = {
		filetypes = { "*", "!vim" },
		user_default_options = {
			mode = "background",
			RGB = true,
			RRGGBB = true,
			RRGGBBAA = true,
			names = false,
			rgb_fn = true,
			hsl_fn = true,
			css = true,
			css_fn = true,
		},
	},
}
