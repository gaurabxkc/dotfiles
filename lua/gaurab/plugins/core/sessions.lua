return {
	"rmagatti/auto-session",
	version = "*",
	config = function()
		require("auto-session").setup({
			auto_restore_enabled = false,
			auto_session_suppress_dirs = { "~/", "~/Dev/", "~/Downloads", "~/Documents", "~/Desktop/" },
		})
		vim.keymap.set("n", "<leader>wr", "<cmd>AutoSession restore<CR>", { desc = "Restore session" })
		vim.keymap.set("n", "<leader>ws", "<cmd>AutoSession save<CR>",    { desc = "Save session" })
	end,
}
