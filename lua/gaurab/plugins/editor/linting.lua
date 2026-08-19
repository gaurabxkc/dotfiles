-- nvim-lint is disabled, not deleted.
--
-- Every linter it ran was already running as a language server: the `eslint`
-- LSP covers js/ts/jsx/tsx/svelte, and the `ruff` LSP covers python (both are
-- enabled in plugins/lsp/mason.lua). Running both meant every lint error was
-- reported twice — once by the LSP, once by nvim-lint.
--
-- Removing the duplicates left `linters_by_ft` empty, so the try_lint()
-- autocmd was firing on BufEnter/BufWritePost/InsertLeave for nothing.
--
-- To bring it back for a linter that has NO language server (shellcheck,
-- markdownlint, hadolint, ...): drop `enabled = false`, add the filetype to
-- linters_by_ft, and add the tool to mason-tool-installer's ensure_installed.
-- Do not re-add eslint_d or ruff here unless you first disable their servers.
return {
	"mfussenegger/nvim-lint",
	enabled = false,
	event = { "BufReadPre", "BufNewFile" },
	config = function()
		local lint = require("lint")
		lint.linters_by_ft = {
			-- example: sh = { "shellcheck" },
		}
		local augroup = vim.api.nvim_create_augroup("lint", { clear = true })
		vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "InsertLeave" }, {
			group = augroup,
			callback = function()
				lint.try_lint()
			end,
		})
		vim.keymap.set("n", "<leader>l", function()
			lint.try_lint()
		end, { desc = "Trigger linting" })
	end,
}
