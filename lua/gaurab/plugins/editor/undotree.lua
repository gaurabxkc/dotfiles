-- Visualise the undo tree.
--
-- Pairs with `opt.undofile = true` in core/options.lua: undo history now
-- survives restarts, and this is how you actually reach the branches of it
-- that plain u / <C-r> cannot get back to.
return {
	"mbbill/undotree",
	cmd = { "UndotreeToggle", "UndotreeShow", "UndotreeFocus" },
	keys = {
		-- <leader>ut, not <leader>u: <leader>u is already a toggle PREFIX
		-- (uh inlay hints, ub git blame, ud deleted lines). Mapping the bare
		-- prefix would make all three wait out timeoutlen before firing.
		{ "<leader>ut", "<cmd>UndotreeToggle<CR>", desc = "Toggle undo tree" },
	},
	init = function()
		vim.g.undotree_WindowLayout = 2 -- tree left, diff underneath
		vim.g.undotree_SplitWidth = 32
		vim.g.undotree_SetFocusWhenToggle = 1
	end,
}
