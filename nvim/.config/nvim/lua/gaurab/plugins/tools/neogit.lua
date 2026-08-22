-- Full git workflow inside nvim: stage, unstage, commit, branch, log, rebase.
--
-- Neogit rather than a lazygit float, deliberately: lazygit is not installed
-- here and installing it needs sudo. Neogit is pure Lua on top of the git
-- binary you already have, so it works with no system packages at all.
--
-- gitsigns still owns the per-hunk work (<leader>h*); this is for everything
-- that needs the whole repo in view.
return {
	"NeogitOrg/neogit",
	dependencies = {
		"nvim-lua/plenary.nvim",
		"sindrets/diffview.nvim", -- side-by-side diffs and file history
		"nvim-telescope/telescope.nvim",
	},
	cmd = { "Neogit", "DiffviewOpen", "DiffviewFileHistory" },
	opts = {
		graph_style = "unicode",
		integrations = {
			telescope = true,
			diffview = true,
		},
	},
	keys = {
		{ "<leader>gg", "<cmd>Neogit<CR>", desc = "Neogit (git status)" },
		{ "<leader>gc", "<cmd>Neogit commit<CR>", desc = "Git commit" },
		{ "<leader>gp", "<cmd>Neogit pull<CR>", desc = "Git pull" },
		{ "<leader>gP", "<cmd>Neogit push<CR>", desc = "Git push" },
		{ "<leader>gd", "<cmd>DiffviewOpen<CR>", desc = "Diff working tree" },
		{ "<leader>gh", "<cmd>DiffviewFileHistory %<CR>", desc = "File history" },
		{ "<leader>gH", "<cmd>DiffviewFileHistory<CR>", desc = "Repo history" },
	},
}
