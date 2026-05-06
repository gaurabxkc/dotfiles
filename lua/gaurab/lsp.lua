vim.api.nvim_create_autocmd("LspAttach", {
	group = vim.api.nvim_create_augroup("UserLspConfig", {}),
	callback = function(ev)
		local opts = { buffer = ev.buf, silent = true }
		local k    = vim.keymap

		opts.desc = "LSP references";         k.set("n", "gR",         "<cmd>Telescope lsp_references<CR>", opts)
		opts.desc = "Go to declaration";      k.set("n", "gD",         vim.lsp.buf.declaration, opts)
		opts.desc = "Go to definition";       k.set("n", "gd",         vim.lsp.buf.definition, opts)
		opts.desc = "Implementations";        k.set("n", "gi",         "<cmd>Telescope lsp_implementations<CR>", opts)
		opts.desc = "Type definitions";       k.set("n", "gt",         "<cmd>Telescope lsp_type_definitions<CR>", opts)
		opts.desc = "Code actions";           k.set({"n","v"}, "<leader>ca", vim.lsp.buf.code_action, opts)
		opts.desc = "Smart rename";           k.set("n", "<leader>rn", vim.lsp.buf.rename, opts)
		opts.desc = "Buffer diagnostics";     k.set("n", "<leader>D",  "<cmd>Telescope diagnostics bufnr=0<CR>", opts)
		opts.desc = "Line diagnostics";       k.set("n", "<leader>d",  vim.diagnostic.open_float, opts)
		opts.desc = "Prev diagnostic";        k.set("n", "[d", function() vim.diagnostic.jump({ count=-1, float=true }) end, opts)
		opts.desc = "Next diagnostic";        k.set("n", "]d", function() vim.diagnostic.jump({ count=1, float=true }) end, opts)
		opts.desc = "Hover docs";             k.set("n", "K",          vim.lsp.buf.hover, opts)
		opts.desc = "Restart LSP";            k.set("n", "<leader>rs", ":LspRestart<CR>", opts)
	end,
})

local s = vim.diagnostic.severity
vim.diagnostic.config({
	signs        = { text = { [s.ERROR]=" ",[s.WARN]=" ",[s.HINT]="󰠠 ",[s.INFO]=" " } },
	virtual_text = false,
	update_in_insert = false,
	float = { border = "rounded", source = true },
})
