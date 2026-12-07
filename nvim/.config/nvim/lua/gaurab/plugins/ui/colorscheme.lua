return {
	-- Tokyo Night
	{
		"folke/tokyonight.nvim",
		lazy = false,
		priority = 1000,
		config = function()
			require("tokyonight").setup({
				style = "night",
				transparent = true,
				styles = {
					comments = { italic = true },
					keywords = { italic = true },
					sidebars = "transparent",
					floats = "transparent",
				},
			})
			-- Removed vim.cmd colorscheme here so your ThemePersistence module below actually works!
		end,
	},
	-- Vesper
	{
		"datsfilipe/vesper.nvim",
		lazy = false,
		priority = 1000,
		config = function()
			require("vesper").setup({
				transparent = true, -- Changed to true
				italics = { comments = true, keywords = true, functions = true },
			})
			vim.api.nvim_create_autocmd("ColorScheme", {
				pattern = "vesper",
				callback = function()
					for _, client in ipairs(vim.lsp.get_clients()) do
						client.server_capabilities.semanticTokensProvider = nil
					end
				end,
			})
		end,
	},
	-- Catppuccin
	{
		"catppuccin/nvim",
		name = "catppuccin",
		lazy = false,
		priority = 1000,
		config = function()
			require("catppuccin").setup({
				flavour = "mocha",
				transparent_background = true, -- Added transparency flag
			})
		end,
	},
	-- Gruvbox Material
	{
		"sainnhe/gruvbox-material",
		lazy = false,
		priority = 1000,
		config = function()
			-- "medium" to match the gruvbox-material palette used by theme-set
			vim.g.gruvbox_material_background = "medium"
			vim.g.gruvbox_material_enable_italic = 1
			vim.g.gruvbox_material_transparent_background = 1 -- Correct way to set Gruvbox transparency
		end,
	},
	-- Rose Pine
	{
		"rose-pine/neovim",
		name = "rose-pine",
		lazy = false, -- must be loaded eagerly for ThemePersistence to restore it
		priority = 1000,
		config = function()
			require("rose-pine").setup({
				styles = {
					transparency = true, -- Added Rose Pine transparency flag
				},
			})
		end,
	},
	-- Everforest
	{
		"sainnhe/everforest",
		lazy = false,
		priority = 1000,
		config = function()
			-- "hard" to match the everforest palette used by theme-set
			vim.g.everforest_background = "hard"
			vim.g.everforest_enable_italic = 1
			vim.g.everforest_transparent_background = 1
		end,
	},
	-- Nord
	{
		"gbprod/nord.nvim",
		lazy = false,
		priority = 1000,
		config = function()
			require("nord").setup({
				transparent = true,
				styles = {
					comments = { italic = true },
					keywords = { italic = true },
				},
			})
		end,
	},
	-- Kanagawa
	{
		"rebelot/kanagawa.nvim",
		lazy = false,
		priority = 1000,
		config = function()
			require("kanagawa").setup({
				theme = "wave",
				transparent = true,
				commentStyle = { italic = true },
				keywordStyle = { italic = true },
			})
		end,
	},
	-- Dracula
	{
		"Mofiqul/dracula.nvim",
		lazy = false,
		priority = 1000,
		config = function()
			require("dracula").setup({
				transparent_bg = true,
				italic_comment = true,
			})
		end,
	},

	-- Bamboo -- the colorscheme omarchy's osaka-jade theme selects.
	{
		"ribru17/bamboo.nvim",
		lazy = false,
		priority = 1000,
		config = function()
			require("bamboo").setup({
				-- "vulgaris" is the dark jade variant; "multiplex" is the darker one.
				style = "vulgaris",
				transparent = true,
				code_style = {
					comments = { italic = true },
					keywords = { italic = true },
				},
			})
		end,
	},

	-- Monochrome -- the editor half of the desktop's greyscale palette. The one
	-- colorscheme here with no hue: greys only, which is the point.
	--
	-- It ships no transparency option, unlike every other theme above, so the
	-- backgrounds are cleared on ColorScheme instead -- ghostty runs at
	-- background-opacity 0.85 and a solid editor would be the odd one out.
	{
		"kdheepak/monochrome.nvim",
		lazy = false,
		priority = 1000,
		config = function()
			vim.api.nvim_create_autocmd("ColorScheme", {
				pattern = "monochrome",
				callback = function()
					for _, group in ipairs({
						"Normal",
						"NormalNC",
						"NormalFloat",
						"FloatBorder",
						"SignColumn",
						"LineNr",
						"FoldColumn",
						"EndOfBuffer",
					}) do
						vim.api.nvim_set_hl(0, group, vim.tbl_extend("force", vim.api.nvim_get_hl(0, { name = group }), { bg = "NONE" }))
					end
				end,
			})
		end,
	},

	-- Monokai Pro (Ristretto)
	{
		"loctvl842/monokai-pro.nvim",
		lazy = false,
		priority = 1000,
		config = function()
			require("monokai-pro").setup({
				filter = "ristretto",
				transparent_background = true,
				styles = {
					comment = { italic = true },
					keyword = { italic = true },
				},
			})
		end,
	},

	-- Ayu Mirage
	{
		"Shatur/neovim-ayu",
		lazy = false,
		priority = 1000,
		config = function()
			require("ayu").setup({
				mirage = true,
				overrides = {
					Normal = { bg = "None" },
					NormalNC = { bg = "None" },
					NormalFloat = { bg = "None" },
					ColorColumn = { bg = "None" },
					SignColumn = { bg = "None" },
					Folded = { bg = "None" },
					FoldColumn = { bg = "None" },
					CursorLine = { bg = "None" },
					CursorColumn = { bg = "None" },
					VertSplit = { bg = "None" },
				},
			})
		end,
	},

	-- Solarized Osaka
	{
		"craftzdog/solarized-osaka.nvim",
		lazy = false,
		priority = 1000,
		config = function()
			require("solarized-osaka").setup({
				transparent = true,
				styles = {
					comments = { italic = true },
					keywords = { italic = true },
					sidebars = "transparent",
					floats = "transparent",
				},
			})
		end,
	},

	-- Matte Black
	{
		"tahayvr/matteblack.nvim",
		lazy = false,
		priority = 1000,
		config = function()
			vim.api.nvim_create_autocmd("ColorScheme", {
				pattern = "matteblack",
				callback = function()
					for _, group in ipairs({
						"Normal",
						"NormalNC",
						"NormalFloat",
						"FloatBorder",
						"SignColumn",
						"LineNr",
						"FoldColumn",
						"EndOfBuffer",
					}) do
						vim.api.nvim_set_hl(0, group, vim.tbl_extend("force", vim.api.nvim_get_hl(0, { name = group }), { bg = "NONE" }))
					end
				end,
			})
		end,
	},

	-- Theme persistence: remembers your last theme across restarts.
	--
	-- priority 900 is deliberate and must stay BELOW every theme above (1000):
	-- this block runs `:colorscheme`, and a theme whose setup() has not run yet
	-- gets applied with its defaults. That is what silently dropped
	-- catppuccin's transparent_background — it serves precompiled highlights,
	-- so applying it before setup() meant a solid #1E1E2E background.
	{
		"Custom/ThemePersistence",
		dir = vim.fn.stdpath("config"),
		lazy = false,
		priority = 900,
		config = function()
			local theme_file = vim.fn.stdpath("data") .. "/last_theme.txt"
			vim.api.nvim_create_autocmd("ColorScheme", {
				callback = function(ev)
					local t = (ev.match and ev.match ~= "") and ev.match or vim.g.colors_name
					if t then
						local f = io.open(theme_file, "w")
						if f then
							f:write(t)
							f:close()
						end
					end
				end,
			})
			local f = io.open(theme_file, "r")
			if f then
				local t = f:read("*all"):gsub("%s+", "")
				f:close()
				if not pcall(vim.cmd.colorscheme, t) then
					vim.cmd.colorscheme("tokyonight")
				end
			else
				vim.cmd.colorscheme("tokyonight")
			end
		end,
	},
}
