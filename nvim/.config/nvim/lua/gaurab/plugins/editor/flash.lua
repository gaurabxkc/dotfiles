-- Fast cursor jump. zk to jump, Zk for treesitter jump.
-- r (operator-pending) REMOVED to avoid overriding built-in replace character
return {
	"folke/flash.nvim",
	event = "VeryLazy",
	opts = {},
	keys = {
		{
			"zk",
			function()
				require("flash").jump()
			end,
			mode = { "n", "x", "o" },
			desc = "Flash jump",
		},
		{
			"Zk",
			function()
				require("flash").treesitter()
			end,
			mode = { "n", "x", "o" },
			desc = "Flash treesitter",
		},
		-- Operator-pending only. It used to include "x" (visual), which shadowed
		-- visual-line replace — the same reason "r" was dropped from this list.
		{
			"R",
			function()
				require("flash").treesitter_search()
			end,
			mode = { "o" },
			desc = "Flash treesitter search",
		},
		{
			"<c-s>",
			function()
				require("flash").toggle()
			end,
			mode = { "c" },
			desc = "Toggle flash search",
		},
	},
}
