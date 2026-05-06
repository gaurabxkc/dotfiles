return {
	"nvim-treesitter/nvim-treesitter",
	build = ":TSUpdate",
	event = { "BufReadPre", "BufNewFile" },
	dependencies = { "nvim-treesitter/nvim-treesitter-textobjects" },
	config = function()
		local install = require("nvim-treesitter.install")
		install.compilers  = { "C:\\msys64\\mingw64\\bin\\gcc.exe" }
		install.prefer_git = false

		local ok, configs = pcall(require, "nvim-treesitter.configs")
		if not ok then return end

		configs.setup({
			ensure_installed = {
				"html","css","javascript","typescript","tsx","json","jsonc",
				"c","cpp","rust","go","python","lua","bash",
				"yaml","toml","markdown","markdown_inline",
				"vim","vimdoc","query",
			},
			sync_install  = false,
			auto_install  = true,
			ignore_install = {},
			highlight = {
				enable = true,
				disable = function(_, buf)
					local ok2, stats = pcall(vim.loop.fs_stat, vim.api.nvim_buf_get_name(buf))
					if ok2 and stats and stats.size > 500 * 1024 then return true end
				end,
				additional_vim_regex_highlighting = { "markdown" },
			},
			indent = { enable = true, disable = { "python" } },
			incremental_selection = {
				enable = true,
				keymaps = {
					init_selection    = "<C-Space>",
					node_incremental  = "<C-Space>",
					scope_incremental = "<C-s>",
					node_decremental  = "<M-Space>",
				},
			},
		})

		vim.opt.foldmethod = "expr"
		vim.opt.foldexpr   = "nvim_treesitter#foldexpr()"
		vim.opt.foldenable = false

		vim.keymap.set("n", "<leader>Ti", vim.show_pos,           { desc = "Show TS captures" })
		vim.keymap.set("n", "<leader>Tp", "<cmd>InspectTree<CR>", { desc = "TS node inspector" })
	end,
}
