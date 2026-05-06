return {
	-- Tokyo Night
	{
		"folke/tokyonight.nvim",
		lazy = false, priority = 1000,
		config = function()
			require("tokyonight").setup({
				style = "night",
				styles = { comments = { italic = true }, keywords = { italic = true } },
			})
		end,
	},
	-- Vesper
	{
		"datsfilipe/vesper.nvim",
		lazy = false,
		config = function()
			require("vesper").setup({
				transparent = false,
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
	{ "catppuccin/nvim", name = "catppuccin", lazy = false,
		config = function() require("catppuccin").setup({ flavour = "mocha" }) end },
	-- Gruvbox Material
	{ "sainnhe/gruvbox-material", lazy = false,
		config = function()
			vim.g.gruvbox_material_background    = "hard"
			vim.g.gruvbox_material_enable_italic = 1
		end },
	-- Rose Pine (lazy — available to switch to but does not auto-apply)
	{ "rose-pine/neovim", name = "rose-pine", lazy = true },

	-- Theme persistence: remembers your last theme across restarts
	{
		"Custom/ThemePersistence",
		dir      = vim.fn.stdpath("config"),
		lazy     = false,
		priority = 900,
		config   = function()
			local theme_file = vim.fn.stdpath("data") .. "/last_theme.txt"
			vim.api.nvim_create_autocmd("ColorScheme", {
				callback = function()
					local t = vim.g.colors_name
					if t then
						local f = io.open(theme_file, "w")
						if f then f:write(t); f:close() end
					end
				end,
			})
			local f = io.open(theme_file, "r")
			if f then
				local t = f:read("*all"):gsub("%s+", ""); f:close()
				if not pcall(vim.cmd.colorscheme, t) then
					vim.cmd.colorscheme("tokyonight")
				end
			else
				vim.cmd.colorscheme("tokyonight")
			end
		end,
	},
}
