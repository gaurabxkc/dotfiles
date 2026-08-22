-- Project-wide find AND replace.
--
-- Telescope's live_grep (<leader>fs) can only show you matches; there was no
-- way to rewrite them. grug-far opens a buffer where you edit the search and
-- replacement, see every match update live, then apply across the repo.
-- Uses the ripgrep already on this system.
--
-- Bound under <leader>r (rename/replace/restart), NOT <leader>s -- that prefix
-- already belongs to window splits (sv/sh/se/sx/sm).
return {
	"MagicDuck/grug-far.nvim",
	cmd = { "GrugFar", "GrugFarWithin" },
	opts = {
		headerMaxWidth = 80,
	},
	keys = {
		{
			"<leader>rr",
			function()
				require("grug-far").open({ transient = true })
			end,
			mode = { "n" },
			desc = "Search & replace (project)",
		},
		{
			"<leader>rr",
			function()
				require("grug-far").with_visual_selection({ transient = true })
			end,
			mode = { "v" },
			desc = "Search & replace (selection)",
		},
		{
			"<leader>rw",
			function()
				require("grug-far").open({
					transient = true,
					prefills = { search = vim.fn.expand("<cword>") },
				})
			end,
			desc = "Search & replace word under cursor",
		},
	},
}
