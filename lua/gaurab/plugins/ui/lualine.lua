return {
	"nvim-lualine/lualine.nvim",
	dependencies = { "nvim-tree/nvim-web-devicons" },
	config = function()
		local lazy_status = require("lazy.status")
		local colors = {
			bg = "#101010",
			fg = "#FFFFFF",
			yellow = "#FFC799",
			green = "#99FFE4",
			orange = "#FF9940",
			violet = "#D0A9E5",
			magenta = "#E5A9A9",
			blue = "#85B5FF",
			red = "#FF8080",
			darkblue = "#505050",
		}
		local theme = {
			normal = {
				a = { bg = colors.bg, fg = colors.fg, gui = "bold" },
				b = { bg = colors.bg, fg = colors.fg },
				c = { bg = colors.bg, fg = colors.fg },
			},
			insert = {
				a = { bg = colors.orange, fg = colors.bg, gui = "bold" },
				b = { bg = colors.bg, fg = colors.fg },
				c = { bg = colors.bg, fg = colors.fg },
			},
			visual = {
				a = { bg = colors.magenta, fg = colors.bg, gui = "bold" },
				b = { bg = colors.bg, fg = colors.fg },
				c = { bg = colors.bg, fg = colors.fg },
			},
			command = {
				a = { bg = colors.green, fg = colors.bg, gui = "bold" },
				b = { bg = colors.bg, fg = colors.fg },
				c = { bg = colors.bg, fg = colors.fg },
			},
			replace = {
				a = { bg = colors.red, fg = colors.bg, gui = "bold" },
				b = { bg = colors.bg, fg = colors.fg },
				c = { bg = colors.bg, fg = colors.fg },
			},
			inactive = {
				a = { bg = colors.bg, fg = colors.darkblue, gui = "bold" },
				b = { bg = colors.bg, fg = colors.darkblue },
				c = { bg = colors.bg, fg = colors.darkblue },
			},
		}
		package.loaded["lualine.themes.vesper"] = theme
		require("lualine").setup({
			options = { theme = "auto" },
			sections = {
				lualine_x = {
					{ lazy_status.updates, cond = lazy_status.has_updates, color = { fg = colors.orange } },
					{ "encoding" },
					{ "fileformat" },
					{ "filetype" },
				},
			},
		})
	end,
}
