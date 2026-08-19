return {
	"rmagatti/auto-session",
	version = "*",
	init = function()
		-- auto-session's own healthcheck asks for this: without 'localoptions'
		-- a restored session comes back with filetype and syntax highlighting
		-- unset in its windows.
		vim.o.sessionoptions =
			"blank,buffers,curdir,folds,help,tabpages,winsize,winpos,terminal,localoptions"
	end,
	config = function()
		require("auto-session").setup({
			-- `auto_restore`, not `auto_restore_enabled` — the old name still
			-- works via a rename map, but flags the whole config as legacy in
			-- :checkhealth.
			auto_restore = false,
			suppressed_dirs = { "~/", "~/Dev/", "~/Downloads", "~/Documents", "~/Desktop/" },
		})
		vim.keymap.set("n", "<leader>wr", "<cmd>AutoSession restore<CR>", { desc = "Restore session" })
		vim.keymap.set("n", "<leader>ws", "<cmd>AutoSession save<CR>", { desc = "Save session" })
	end,
}
