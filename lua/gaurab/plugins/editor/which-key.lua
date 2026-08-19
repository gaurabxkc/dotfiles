-- return {
-- 	"folke/which-key.nvim",
-- 	event = "VeryLazy",
--
-- 	init = function()
-- 		vim.o.timeout = true
-- 		vim.o.timeoutlen = 500
-- 	end,
-- 	opts = {
--
-- 		preset = "helix",
-- 		win = { width = { min = 20, max = 50 }, border = "rounded" },
-- 		layout = { height = { min = 4, max = 25 }, spacing = 3, align = "center" },
-- 		filter = function(m)
-- 			return m.desc and m.desc ~= ""
-- 		end,
-- 	},
-- 	keys = {
-- 		{
-- 			"<leader>?",
-- 			function()
-- 				require("which-key").show({ global = false })
-- 			end,
-- 			desc = "Buffer local keymaps (which-key)",
-- 		},
-- 	},
--
-- }
--
return {
	"folke/which-key.nvim",
	event = "VeryLazy",

	init = function()
		vim.o.timeout = true
		vim.o.timeoutlen = 500
	end,
	opts = {
		preset = "helix",
		win = { width = { min = 20, max = 50 }, border = "rounded" },
		layout = { height = { min = 4, max = 25 }, spacing = 3, align = "center" },
		filter = function(m)
			return m.desc and m.desc ~= ""
		end,
		-- ADDED: This registers your surround keys so which-key passes your filter
		spec = {
			{ "ys", group = "Add Surround", mode = "n" },
			{ "cs", group = "Change Surround", mode = "n" },
			{ "ds", group = "Delete Surround", mode = "n" },
			{ "yss", desc = "Surround Line", mode = "n" },
		},
	},
	keys = {
		{
			"<leader>?",
			function()
				require("which-key").show({ global = false })
			end,
			desc = "Buffer local keymaps (which-key)",
		},
	},
}
