-- Pins the enclosing function/class/if header to the top of the window when
-- its opening line has scrolled off. Most useful in long Python and TS files,
-- where you otherwise lose track of which branch you are reading.
return {
	"nvim-treesitter/nvim-treesitter-context",
	event = { "BufReadPre", "BufNewFile" },
	opts = {
		max_lines = 3, -- never eat more than 3 lines of the window
		multiline_threshold = 1, -- collapse a long signature to one line
		trim_scope = "outer", -- when over budget, drop the outermost context
		mode = "cursor",
		separator = "─",
	},
	keys = {
		{
			"[x",
			function()
				require("treesitter-context").go_to_context(vim.v.count1)
			end,
			desc = "Jump to context start",
		},
		{
			"<leader>ux",
			"<cmd>TSContextToggle<CR>",
			desc = "Toggle treesitter context",
		},
	},
}
