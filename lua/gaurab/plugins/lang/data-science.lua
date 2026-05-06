return {
	-- Otter: LSP inside markdown code blocks (great for .ipynb via jupytext)
	{
		"jmbuhr/otter.nvim",
		dependencies = { "nvim-treesitter/nvim-treesitter" },
		opts = {},
	},
	-- Jupytext: open .ipynb notebooks as readable markdown
	{
		"GCBallesteros/jupytext.nvim",
		version = "*",
		lazy = false,
		config = function()
			require("jupytext").setup({
				style = "markdown", output_extension = "md", force_ft = "markdown",
			})
		end,
	},
	-- Molten: run code cells interactively inside Neovim
	{
		"benlubas/molten-nvim",
		version      = "^1.0.0",
		dependencies = { "willothy/wezterm.nvim" },
		build        = ":UpdateRemotePlugins",
		init = function()
			vim.g.molten_image_provider    = "wezterm"
			vim.g.molten_auto_open_output  = false
			vim.g.molten_split_direction   = "right"
			vim.g.molten_split_size        = 40
			vim.g.molten_output_virt_lines = true
			vim.g.molten_virt_text_output  = true

			local k = vim.keymap
			k.set("n", "<leader>mi", ":MoltenInit<CR>",              { desc = "Molten: init" })
			k.set("n", "<leader>me", ":MoltenEvaluateOperator<CR>",  { desc = "Molten: evaluate operator" })
			k.set("n", "<leader>ml", ":MoltenEvaluateLine<CR>",      { desc = "Molten: evaluate line" })
			k.set("v", "<leader>me", ":<C-u>MoltenEvaluateVisual<CR>gv", { desc = "Molten: evaluate selection" })
			k.set("n", "<leader>md", ":MoltenDelete<CR>",            { desc = "Molten: delete cell" })
			k.set("n", "<leader>mx", ":MoltenInterrupt<CR>",         { desc = "Molten: interrupt" })
		end,
	},
}
