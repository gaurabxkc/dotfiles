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

		-- Hide unlabelled mappings, but KEEP group nodes. which-key runs this
		-- filter over every entry it adds to its tree (see which-key/tree.lua),
		-- and a group carries `group` rather than `desc` — so a desc-only test
		-- silently discards every group heading in the spec below.
		filter = function(m)
			return (m.desc and m.desc ~= "") or (m.group and m.group ~= "")
		end,

		-- Group names only. No keybinding changes anywhere in this file: the
		-- labels describe the prefixes exactly as they already are, including
		-- the ones that hold more than one kind of thing.
		spec = {
			{ "<leader>b", group = "buffers" },
			{ "<leader>c", group = "code", mode = { "n", "v" } },
			{ "<leader>d", group = "diagnostics" },
			{ "<leader>e", group = "explorer" },
			{ "<leader>f", group = "find" },
			{ "<leader>g", group = "git (neogit)" },
			{ "<leader>h", group = "git hunks" },
			{ "<leader>m", group = "molten + format" },
			{ "<leader>r", group = "rename / replace", mode = { "n", "v" } },
			{ "<leader>s", group = "splits" },
			{ "<leader>t", group = "tabs / theme / treesitter" },
			{ "<leader>u", group = "toggles" },
			{ "<leader>w", group = "sessions" },
			{ "<leader>x", group = "trouble + wrap" },

			-- Non-leader prefixes worth naming too.
			{ "g", group = "goto / LSP" },
			{ "]", group = "next" },
			{ "[", group = "prev" },
			{ "z", group = "fold / flash" },

			-- nvim-surround: these have no desc of their own, so without an
			-- entry here the filter above hides them entirely.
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
