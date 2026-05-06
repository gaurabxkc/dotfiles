return {
	"norcalli/nvim-colorizer.lua",
	version = "*",
	event = { "BufReadPre", "BufNewFile" },
	config = function()
		require("colorizer").setup({ "*", "!vim" }, {
			mode = "background", RGB = true, RRGGBB = true,
			names = false, RRGGBBAA = true,
			rgb_fn = true, hsl_fn = true, css = true, css_fn = true,
		})
	end,
}
