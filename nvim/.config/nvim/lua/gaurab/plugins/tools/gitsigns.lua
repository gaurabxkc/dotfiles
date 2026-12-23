-- Git integration: shows added/changed/removed lines in the sign column.
-- Also provides: inline blame, stage/unstage hunks, diff views.
return {
	"lewis6991/gitsigns.nvim",
	event = { "BufReadPre", "BufNewFile" },
	opts = {
		signs = {
			add           = { text = "▎" },
			change        = { text = "▎" },
			delete        = { text = "" },
			topdelete     = { text = "" },
			changedelete  = { text = "▎" },
			untracked     = { text = "▎" },
		},
		on_attach = function(bufnr)
			local gs = package.loaded.gitsigns
			local function map(mode, l, r, desc)
				vim.keymap.set(mode, l, r, { buffer = bufnr, desc = desc })
			end
			-- Navigation. next_hunk/prev_hunk are @deprecated wrappers around
			-- nav_hunk; calling nav_hunk directly is the supported form.
			map("n", "]h", function() gs.nav_hunk("next") end, "Next git hunk")
			map("n", "[h", function() gs.nav_hunk("prev") end, "Prev git hunk")
			-- Actions
			-- stage_hunk toggles: on an already staged hunk it unstages it, which is
			-- why there is no separate undo_stage_hunk map (that one is deprecated).
			map("n", "<leader>hs", gs.stage_hunk,        "Stage / unstage hunk")
			map("n", "<leader>hr", gs.reset_hunk,        "Reset hunk")
			map("n", "<leader>hS", gs.stage_buffer,      "Stage buffer")
			map("n", "<leader>hR", gs.reset_buffer,      "Reset buffer")
			map("n", "<leader>hp", gs.preview_hunk,      "Preview hunk")
			map("n", "<leader>hb", function() gs.blame_line({ full = true }) end, "Blame line")
			map("n", "<leader>hd", gs.diffthis,          "Diff this file")
			-- Toggles live under <leader>u, alongside <leader>uh (inlay hints).
			-- They used to be <leader>tb / <leader>td, which sat inside the
			-- <leader>t tab-command group (to/tx/tn/tp/tf).
			map("n", "<leader>ub", gs.toggle_current_line_blame, "Toggle line blame")
			map("n", "<leader>ud", gs.preview_hunk_inline,       "Show deleted lines (hunk)")
		end,
	},
}
