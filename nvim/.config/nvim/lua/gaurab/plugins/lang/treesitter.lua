-- =============================================================================
-- treesitter — syntax parsing, highlighting, folding, indentation.
--
-- This file used to have a twin, treesitter-new.lua, declaring the same plugin.
-- The intent was to disable this one, but the spec said `enable = false` and
-- lazy.nvim's key is `enabled` — so it was never disabled, lazy merged both
-- specs, and one of the two `config` functions silently won. They also targeted
-- different APIs: the old `nvim-treesitter.config` module (ensure_installed /
-- highlight / indent tables) versus the current `nvim-treesitter` one
-- (setup + install). Consolidated here onto the current API.
--
-- The FileType autocmd below came from lua/gaurab/treesitter-autocmd.lua, which
-- nothing ever required, so its folding and indent setup never ran.
-- =============================================================================
local parsers = {
	"html",
	"css",
	"javascript",
	"typescript",
	"tsx",
	"json",
	"c",
	"cpp",
	"rust",
	"go",
	"python",
	"lua",
	"bash",
	"yaml",
	"toml",
	"markdown",
	"markdown_inline",
	"vim",
	"vimdoc",
	"query",
	-- gitcommit and diff matter most here: gitsigns is in daily use, and
	-- without them :Git messages and hunk previews are unhighlighted.
	"gitcommit",
	"diff",
	"gitignore",
	"dockerfile",
	"sql",
	"regex",
	"xml",
}

-- Parsers are named after the parser, not the filetype, and a few differ.
local filetype_to_parser = { sh = "bash", tex = "latex" }

return {
	"nvim-treesitter/nvim-treesitter",
	lazy = false,
	build = ":TSUpdate",
	config = function()
		local treesitter = require("nvim-treesitter")

		treesitter.setup({
			install_dir = vim.fn.stdpath("data") .. "/site",
		})

		treesitter.install(parsers)

		-- On the current API nothing starts highlighting for you — it is opt-in
		-- per buffer. Do it for any filetype we have a parser for.
		local wanted = {}
		for _, p in ipairs(parsers) do
			wanted[p] = true
		end

		vim.api.nvim_create_autocmd("FileType", {
			group = vim.api.nvim_create_augroup("gaurab_treesitter", { clear = true }),
			callback = function(args)
				local parser = filetype_to_parser[args.match] or args.match
				if not wanted[parser] then
					return
				end

				-- Skip very large files: treesitter parses the whole buffer and
				-- a multi-megabyte file makes the editor crawl.
				local stat = vim.uv.fs_stat(vim.api.nvim_buf_get_name(args.buf))
				if stat and stat.size > 500 * 1024 then
					return
				end

				if not pcall(vim.treesitter.start, args.buf, parser) then
					return
				end

				vim.wo.foldexpr = "v:lua.vim.treesitter.foldexpr()"
				vim.wo.foldmethod = "expr"
				vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
			end,
		})

		-- Folds available but not applied on open — otherwise every file opens
		-- collapsed, which is rarely what you want.
		vim.opt.foldenable = false

		vim.keymap.set("n", "<leader>ti", vim.show_pos, { desc = "Show TS captures" })
		-- Was <leader>tp, which collided with "previous tab" in core/keymaps.lua.
		vim.keymap.set("n", "<leader>tI", "<cmd>InspectTree<CR>", { desc = "TS node inspector" })
	end,
}
