-- Close and rename HTML/JSX tags automatically. Typing `<div>` writes the
-- closing tag; renaming one end renames the other.
--
-- Earns its place here because this config runs html, cssls, tailwindcss,
-- emmet_ls and ts_ls — plenty of markup, and nothing was handling tags.
return {
	"windwp/nvim-ts-autotag",
	dependencies = { "nvim-treesitter/nvim-treesitter" },
	ft = {
		"html",
		"xml",
		"javascript",
		"javascriptreact",
		"typescript",
		"typescriptreact",
		"svelte",
		"vue",
		"markdown",
	},
	opts = {
		opts = {
			enable_close = true,
			enable_rename = true,
			enable_close_on_slash = false,
		},
	},
}
