-- LSP progress in the corner.
--
-- This matters more here than in most configs: basedpyright is configured with
-- diagnosticMode = "workspace" (plugins/lsp/mason.lua), so on a large project
-- it indexes every file rather than just the open ones. Without a progress
-- indicator that is tens of seconds of complete silence, which reads as a hang.
return {
	"j-hui/fidget.nvim",
	event = "LspAttach",
	opts = {
		progress = {
			display = {
				done_icon = "✓",
				progress_icon = { pattern = "dots", period = 1 },
			},
		},
		notification = {
			window = {
				winblend = 0, -- every theme here is transparent; 100 hides it
			},
		},
	},
}
