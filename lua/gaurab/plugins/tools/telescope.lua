return {
	"nvim-telescope/telescope.nvim",
	dependencies = {
		"nvim-lua/plenary.nvim",
		"nvim-tree/nvim-web-devicons",
		"folke/todo-comments.nvim",
		-- Compiled sorter. Telescope's pure-Lua fallback is noticeably slower
		-- once a repo gets big; this is the same algorithm fzf uses.
		{ "nvim-telescope/telescope-fzf-native.nvim", build = "make" },
		-- Routes vim.ui.select() through Telescope. Without it, <leader>ca
		-- (code actions) renders as a numbered list in the cmdline.
		"nvim-telescope/telescope-ui-select.nvim",
	},
	config = function()
		local telescope = require("telescope")
		local actions = require("telescope.actions")
		telescope.setup({
			defaults = {
				path_display = { "smart" },
				mappings = {
					i = {
						["<C-k>"] = actions.move_selection_previous,
						["<C-j>"] = actions.move_selection_next,
						["<C-q>"] = actions.send_selected_to_qflist + actions.open_qflist,
					},
				},
			},
			extensions = {
				fzf = {
					fuzzy = true,
					override_generic_sorter = true,
					override_file_sorter = true,
					case_mode = "smart_case",
				},
				["ui-select"] = {
					require("telescope.themes").get_dropdown({}),
				},
			},
		})
		telescope.load_extension("fzf")
		telescope.load_extension("ui-select")

		local k = vim.keymap
		k.set("n", "<leader>ff", "<cmd>Telescope find_files<cr>", { desc = "Find files" })
		k.set("n", "<leader>fr", "<cmd>Telescope oldfiles<cr>", { desc = "Recent files" })
		k.set("n", "<leader>fs", "<cmd>Telescope live_grep<cr>", { desc = "Find string in cwd" })
		k.set("n", "<leader>fc", "<cmd>Telescope grep_string<cr>", { desc = "Find string under cursor" })
		k.set("n", "<leader>ft", "<cmd>TodoTelescope<cr>", { desc = "Find todos" })
		k.set("n", "<leader>fb", "<cmd>Telescope buffers<cr>", { desc = "Find buffer" })
		k.set("n", "<leader>fh", "<cmd>Telescope help_tags<cr>", { desc = "Help tags" })
		k.set("n", "<leader>fk", "<cmd>Telescope keymaps<cr>", { desc = "Find keymap" })
	end,
}
