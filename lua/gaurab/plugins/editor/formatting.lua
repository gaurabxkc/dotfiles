return {
	"stevearc/conform.nvim",
	event = { "BufReadPre", "BufNewFile" },
	config = function()
		local conform = require("conform")
		conform.setup({
			formatters_by_ft = {
				javascript = { "prettier" },
				typescript = { "prettier" },
				javascriptreact = { "prettier" },
				typescriptreact = { "prettier" },
				svelte = { "prettier" },
				css = { "prettier" },
				html = { "prettier" },
				json = { "prettier" },
				yaml = { "prettier" },
				markdown = { "prettier" },
				graphql = { "prettier" },
				lua = { "stylua" },
				python = { "ruff_format" },
			},
			-- Format on save UNLESS it has been switched off for this buffer or
			-- globally. Without this escape hatch, opening a file from someone
			-- else's project and pressing :w reformats the entire file into your
			-- diff — the change is unrelated to your work and impossible to
			-- review.
			format_on_save = function(bufnr)
				if vim.b[bufnr].disable_autoformat or vim.g.disable_autoformat then
					return nil
				end
				return { lsp_format = "fallback", async = false, timeout_ms = 1000 }
			end,
		})

		vim.keymap.set({ "n", "v" }, "<leader>mp", function()
			conform.format({ lsp_format = "fallback", async = false, timeout_ms = 1000 })
		end, { desc = "Format file / range" })

		-- :FormatDisable  -> this buffer only
		-- :FormatDisable! -> every buffer, until re-enabled
		vim.api.nvim_create_user_command("FormatDisable", function(args)
			if args.bang then
				vim.g.disable_autoformat = true
				vim.notify("Autoformat disabled globally", vim.log.levels.INFO)
			else
				vim.b.disable_autoformat = true
				vim.notify("Autoformat disabled for this buffer", vim.log.levels.INFO)
			end
		end, { desc = "Disable format-on-save (! for all buffers)", bang = true })

		vim.api.nvim_create_user_command("FormatEnable", function()
			vim.b.disable_autoformat = false
			vim.g.disable_autoformat = false
			vim.notify("Autoformat enabled", vim.log.levels.INFO)
		end, { desc = "Re-enable format-on-save" })

		vim.keymap.set("n", "<leader>uf", function()
			if vim.b.disable_autoformat or vim.g.disable_autoformat then
				vim.cmd("FormatEnable")
			else
				vim.cmd("FormatDisable")
			end
		end, { desc = "Toggle format-on-save (buffer)" })
	end,
}
