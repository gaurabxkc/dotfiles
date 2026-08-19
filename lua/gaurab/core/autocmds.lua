local function augroup(name)
	return vim.api.nvim_create_augroup("gaurab_" .. name, { clear = true })
end

-- Briefly highlight whatever was just yanked. The cheapest possible confirmation
-- that a motion grabbed what you meant it to.
vim.api.nvim_create_autocmd("TextYankPost", {
	group = augroup("yank_highlight"),
	callback = function()
		vim.hl.on_yank({ higroup = "IncSearch", timeout = 150 })
	end,
})

-- conceallevel is deliberately NOT global: it hides syntax in every filetype
-- with conceal rules (quotes in JSON, anchors in YAML), not just markdown.
vim.api.nvim_create_autocmd("FileType", {
	group = augroup("conceal"),
	pattern = { "markdown", "quarto" },
	callback = function()
		vim.opt_local.conceallevel = 2
	end,
})

-- Restore the cursor to where you left off in this file.
vim.api.nvim_create_autocmd("BufReadPost", {
	group = augroup("last_position"),
	callback = function(args)
		local mark = vim.api.nvim_buf_get_mark(args.buf, '"')
		local lines = vim.api.nvim_buf_line_count(args.buf)
		if mark[1] > 0 and mark[1] <= lines then
			pcall(vim.api.nvim_win_set_cursor, 0, mark)
		end
	end,
})

-- q closes throwaway windows, and they should never land in the buffer list.
vim.api.nvim_create_autocmd("FileType", {
	group = augroup("close_with_q"),
	pattern = { "help", "qf", "man", "checkhealth", "lspinfo", "startuptime", "notify" },
	callback = function(args)
		vim.bo[args.buf].buflisted = false
		vim.keymap.set("n", "q", "<cmd>close<CR>", { buffer = args.buf, silent = true })
	end,
})
