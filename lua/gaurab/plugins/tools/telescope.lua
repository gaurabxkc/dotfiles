return {
	"nvim-telescope/telescope.nvim",
	dependencies = { "nvim-lua/plenary.nvim", "nvim-tree/nvim-web-devicons", "folke/todo-comments.nvim" },
	config = function()
		local telescope = require("telescope")
		local actions   = require("telescope.actions")
		telescope.setup({
			defaults = {
				path_display = { "smart" },
				mappings = { i = {
					["<C-k>"] = actions.move_selection_previous,
					["<C-j>"] = actions.move_selection_next,
					["<C-q>"] = actions.send_selected_to_qflist + actions.open_qflist,
				}},
			},
		})
		local k = vim.keymap
		k.set("n", "<leader>ff", "<cmd>Telescope find_files<cr>",   { desc = "Find files" })
		k.set("n", "<leader>fr", "<cmd>Telescope oldfiles<cr>",     { desc = "Recent files" })
		k.set("n", "<leader>fs", "<cmd>Telescope live_grep<cr>",    { desc = "Find string in cwd" })
		k.set("n", "<leader>fc", "<cmd>Telescope grep_string<cr>",  { desc = "Find string under cursor" })
		k.set("n", "<leader>ft", "<cmd>TodoTelescope<cr>",          { desc = "Find todos" })
	end,
}
