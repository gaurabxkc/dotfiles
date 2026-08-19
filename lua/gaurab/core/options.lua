vim.cmd("let g:netrw_liststyle = 3")
local opt = vim.opt
opt.relativenumber = true
opt.number = true
opt.tabstop = 2
opt.shiftwidth = 2
opt.expandtab = true
opt.autoindent = true
opt.wrap = true -- line wrapping enabled (toggle: <leader>xx)
opt.ignorecase = true
opt.smartcase = true
opt.cursorline = true
opt.termguicolors = true
opt.background = "dark"
opt.signcolumn = "yes"
opt.backspace = "indent,eol,start"
opt.splitright = true
opt.splitbelow = true
opt.swapfile = false
-- swapfile is off, so undofile is the only thing standing between you and a
-- lost afternoon: it keeps the undo tree in ~/.local/state/nvim/undo across
-- restarts. Without both, a crash loses everything unwritten.
opt.undofile = true
opt.cmdheight = 1
opt.clipboard = "unnamedplus"
-- Drives CursorHold: gitsigns' line blame and LSP hover-ish idle events fire
-- off this. The 4000ms default makes them feel broken rather than slow.
opt.updatetime = 250
opt.scrolloff = 8
-- Was a Windows Anaconda path left over from another machine, which broke the
-- Python remote plugin host entirely (and with it molten-nvim).
vim.g.python3_host_prog = "/usr/bin/python3"

-- conceallevel used to be global, which hid syntax in every filetype that has
-- conceal rules — quotes in JSON, anchors in YAML — not just markdown, which
-- is the only place it was wanted.
vim.api.nvim_create_autocmd("FileType", {
	group = vim.api.nvim_create_augroup("gaurab_conceal", { clear = true }),
	pattern = { "markdown", "quarto" },
	callback = function()
		vim.opt_local.conceallevel = 2
	end,
})
--
-- vim.api.nvim_create_autocmd("FileType", {
--   pattern = { "markdown", "quarto" },
--   callback = function()
--     vim.schedule(function()
--       require("otter").activate({ "python" }, true, true, nil)
--     end)
--   end,
-- })
