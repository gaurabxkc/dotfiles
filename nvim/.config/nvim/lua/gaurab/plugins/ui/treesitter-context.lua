-- Pins the enclosing function/class/if header to the top of the window when
-- its opening line has scrolled off. Most useful in long Python and TS files,
-- where you otherwise lose track of which branch you are reading.
-- Disabled: the pinned header ate window space and was more distracting than
-- useful. Kept rather than deleted — flip `enabled` back to true to restore it,
-- along with [x (jump to context) and <leader>ux (toggle).
return {
	"nvim-treesitter/nvim-treesitter-context",
	enabled = false,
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
