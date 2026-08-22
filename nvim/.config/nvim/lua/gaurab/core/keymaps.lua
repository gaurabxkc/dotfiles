vim.g.mapleader = " "
local k = vim.keymap

k.set("i", "jk", "<ESC>", { desc = "Exit insert mode" })
k.set("n", "<leader>nh", ":nohl<CR>", { desc = "Clear search highlights" })
k.set("n", "x", '"_x')
k.set("n", "<leader>+", "<C-a>", { desc = "Increment number" })
k.set("n", "<leader>-", "<C-x>", { desc = "Decrement number" })
k.set("n", "<leader>sv", "<C-w>v", { desc = "Split vertically" })
k.set("n", "<leader>sh", "<C-w>s", { desc = "Split horizontally" })
k.set("n", "<leader>se", "<C-w>=", { desc = "Equal split sizes" })
k.set("n", "<leader>sx", "<cmd>close<CR>", { desc = "Close split" })
k.set("n", "<leader>to", "<cmd>tabnew<CR>", { desc = "New tab" })
k.set("n", "<leader>tx", "<cmd>tabclose<CR>", { desc = "Close tab" })
k.set("n", "<leader>tn", "<cmd>tabn<CR>", { desc = "Next tab" })
k.set("n", "<leader>tp", "<cmd>tabp<CR>", { desc = "Prev tab" })
k.set("n", "<leader>tf", "<cmd>tabnew %<CR>", { desc = "Buffer in new tab" })
-- Buffers. There were five tab mappings and none for buffers, even though
-- buffers are what you actually accumulate. [b/]b follow the same unimpaired
-- convention as [d/]d, [h/]h, [t/]t already in this config.
k.set("n", "]b", "<cmd>bnext<CR>", { desc = "Next buffer" })
k.set("n", "[b", "<cmd>bprevious<CR>", { desc = "Prev buffer" })
k.set("n", "<leader>bb", "<cmd>e #<CR>", { desc = "Alternate buffer" })
k.set("n", "<leader>bd", "<cmd>bdelete<CR>", { desc = "Delete buffer" })
k.set("n", "<leader>bD", "<cmd>bdelete!<CR>", { desc = "Delete buffer (force)" })
k.set("n", "<leader>bo", function()
	local cur = vim.api.nvim_get_current_buf()
	for _, b in ipairs(vim.api.nvim_list_bufs()) do
		if b ~= cur and vim.bo[b].buflisted and not vim.bo[b].modified then
			vim.api.nvim_buf_delete(b, {})
		end
	end
end, { desc = "Delete other buffers" })

k.set("n", "<C-d>", "<C-d>zz", { desc = "Scroll down centered" })
k.set("n", "<C-u>", "<C-u>zz", { desc = "Scroll up centered" })
k.set("n", "<leader>xx", ":set wrap!<CR>", { desc = "Toggle word wrap" })
k.set("n", "<leader>os", ":w<CR>", { desc = "Save file" })
k.set("n", "<leader>v", "<C-v>", { desc = "Visual block mode" })
k.set("n", "<leader>th", "<cmd>Telescope colorscheme<CR>", { desc = "Switch theme" })
k.set("n", "<leader>uh", function()
	vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled())
end, { desc = "Toggle inlay hints" })
k.set("n", "<A-j>", ":m .+1<CR>==", { noremap = true, silent = true, desc = "Move line down" })
k.set("v", "<A-j>", ":m '>+1<CR>gv=gv", { noremap = true, silent = true, desc = "Move line down" })
k.set("i", "<A-j>", "<Esc>:m .+1<CR>==gi", { noremap = true, silent = true, desc = "Move line down" })
k.set("n", "<A-k>", ":m .-2<CR>==", { noremap = true, silent = true, desc = "Move line up" })
k.set("v", "<A-k>", ":m '<-2<CR>gv=gv", { noremap = true, silent = true, desc = "Move line up" })
k.set("i", "<A-k>", "<Esc>:m .-2<CR>==gi", { noremap = true, silent = true, desc = "Move line up" })
