return {
	-- ─── Core commenter ────────────────────────────────────────────────
	{
		"numToStr/Comment.nvim",
		dependencies = {
			"JoosepAlviste/nvim-ts-context-commentstring",
		},
		event = "BufReadPost",
		config = function()
			require("ts_context_commentstring").setup({
				enable_autocmd = false,
			})

			require("Comment").setup({
				post_hook = nil,
				pre_hook = require("ts_context_commentstring.integrations.comment_nvim").create_pre_hook(),

				padding = true, -- space after comment char
				sticky = true, -- cursor stays in place
				ignore = nil, -- or "^$" to skip blank lines

				toggler = { line = "gcc", block = "gbc" },
				opleader = { line = "gc", block = "gb" },
				extra = {
					above = "gcO", -- comment on line above
					below = "gco", -- comment on line below
					eol = "gcA", -- comment at end of line
				},
				mappings = { basic = true, extra = true },
			})
		end,
	},

	-- ─── TODO highlights + telescope picker ────────────────────────────
	{
		"folke/todo-comments.nvim",
		dependencies = { "nvim-lua/plenary.nvim" },
		event = "BufReadPost",
		config = function()
			require("todo-comments").setup({
				signs = true,
				sign_priority = 8,
				keywords = {
					FIX = {
						icon = " ",
						color = "error",
						alt = { "FIXME", "BUG", "FIXIT", "ISSUE" },
					},
					TODO = { icon = " ", color = "info" },
					HACK = { icon = " ", color = "warning", alt = { "XXX" } },
					WARN = {
						icon = " ",
						color = "warning",
						alt = { "WARNING", "XXX" },
					},
					PERF = {
						icon = " ",
						alt = { "OPTIM", "PERFORMANCE", "OPTIMIZE" },
					},
					NOTE = { icon = "󰙏 ", color = "hint", alt = { "INFO" } },
					TEST = {
						icon = "⏲ ",
						color = "test",
						alt = { "TESTING", "PASSED", "FAILED" },
					},
				},
				gui_style = {
					fg = "NONE",
					bg = "BOLD",
				},
				merge_keywords = true,
				highlight = {
					multiline = true,
					multiline_pattern = "^.",
					multiline_context = 10,
					before = "",
					keyword = "wide", -- "fg", "bg", "wide", "wide_bg"
					after = "fg",
					pattern = [[.*<(KEYWORDS)\s*:]],
					comments_only = true,
					max_line_len = 400,
					exclude = {},
				},
				colors = {
					error = { "DiagnosticError", "ErrorMsg", "#DC2626" },
					warning = { "DiagnosticWarn", "WarningMsg", "#FBBF24" },
					info = { "DiagnosticInfo", "#2563EB" },
					hint = { "DiagnosticHint", "#10B981" },
					default = { "Identifier", "#7C3AED" },
					test = { "Identifier", "#FF006E" },
				},
				search = {
					command = "rg",
					args = {
						"--color=never",
						"--no-heading",
						"--with-filename",
						"--line-number",
						"--column",
					},
					pattern = [[\b(KEYWORDS):]],
				},
			})
			local todo = require("todo-comments")

			vim.keymap.set("n", "]t", function()
				todo.jump_next()
			end, { desc = "Next todo" })
			vim.keymap.set("n", "[t", function()
				todo.jump_prev()
			end, { desc = "Prev todo" })
		end,
	},
}
