-- Multi-cursor: Ctrl-n to select next occurrence
return {
	"mg979/vim-visual-multi",
	branch = "master",
	init = function()
		vim.g.VM_maps = {
			["Find Under"]         = "<C-n>",
			["Find Subword Under"] = "<C-n>",
			["Find Prev"]          = "<C-p>",
		}
	end,
}
