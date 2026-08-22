return {
	"nvim-tree/nvim-tree.lua",
	dependencies = { "nvim-tree/nvim-web-devicons" },
	config = function()
		vim.g.loaded_netrw = 1
		vim.g.loaded_netrwPlugin = 1
		require("nvim-tree").setup({
			view = { width = 30, side = "right", relativenumber = true },
			renderer = {
				indent_markers = { enable = true },
				icons = {
					glyphs = {
						folder = {
							arrow_closed = "",
							arrow_open = "",
							default = "",
							open = "",
							empty = "",
							empty_open = "",
							symlink = "",
							symlink_open = "",
						},
					},
				},
			},
			actions = { open_file = { window_picker = { enable = false } } },
			filters = { custom = { ".DS_Store" } },
			git = { ignore = false },
		})
		local k = vim.keymap
		k.set("n", "<leader>ee", "<cmd>NvimTreeToggle<CR>", { desc = "Toggle file explorer" })
		k.set("n", "<leader>ef", "<cmd>NvimTreeFindFileToggle<CR>", { desc = "Explorer: find current file" })
		k.set("n", "<leader>ec", "<cmd>NvimTreeCollapse<CR>", { desc = "Explorer: collapse" })
		k.set("n", "<leader>er", "<cmd>NvimTreeRefresh<CR>", { desc = "Explorer: refresh" })
	end,
}
