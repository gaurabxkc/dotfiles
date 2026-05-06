-- =============================================================================
-- lazy.lua — plugin manager
-- Plugins organised by folder:
--   core/   fundamental behaviour (plenary, autopairs, sessions)
--   ui/     visual (colorscheme, lualine, nvim-tree, alpha, ...)
--   editor/ editing (surround, flash, comments, formatting, ...)
--   lsp/    language servers (mason, blink-cmp, lazydev)
--   tools/  telescope, trouble, todo, git
--   lang/   treesitter, data science
-- =============================================================================
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.loop.fs_stat(lazypath) then
	vim.fn.system({
		"git",
		"clone",
		"--filter=blob:none",
		"https://github.com/folke/lazy.nvim.git",
		"--branch=stable",
		lazypath,
	})
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
	{ import = "gaurab.plugins.core" },
	{ import = "gaurab.plugins.ui" },
	{ import = "gaurab.plugins.editor" },
	{ import = "gaurab.plugins.lsp" },
	{ import = "gaurab.plugins.tools" },
	{ import = "gaurab.plugins.lang" },
}, {
	checker = { enabled = true, notify = false },
	change_detection = { notify = false },
})
