-- =============================================================================
-- Notebook / REPL stack.
--
-- THREE OF THESE FOUR PLUGINS CANNOT WORK UNTIL SYSTEM PACKAGES ARE INSTALLED.
-- They were loading eagerly at every startup and failing silently:
--
--   molten-nvim   needs pynvim. `~/.local/share/nvim/rplugin.vim` currently has
--                 no python3 section at all, which means :UpdateRemotePlugins
--                 never registered molten and :MoltenInit does not exist as a
--                 command — the <leader>m* maps below point at nothing.
--   jupytext.nvim shells out to a `jupytext` binary that is not on PATH.
--   image.nvim    shells out to ImageMagick (`magick`); not on PATH either.
--
-- To make the whole stack live:
--   sudo pacman -S python-pynvim imagemagick   # both in [extra]
--   yay -S python-jupytext                     # AUR only, not in [extra]
--   then, inside nvim:  :UpdateRemotePlugins   and restart
--
-- Do NOT reach for `pip install --user` here: this system's Python is
-- PEP 668 externally-managed, so pip refuses to touch site-packages.
-- pynvim in particular must land where /usr/bin/python3 can see it
-- (that is what vim.g.python3_host_prog points at), which the pacman
-- package does and a venv would not.
--
-- Check progress any time with `:checkhealth provider` and `:checkhealth image`.
-- otter.nvim is pure Lua and works today regardless.
-- =============================================================================
return {
	-- Otter: LSP inside markdown code blocks (great for .ipynb via jupytext)
	{
		"jmbuhr/otter.nvim",
		dependencies = { "nvim-treesitter/nvim-treesitter" },
		ft = { "markdown", "quarto" },
		opts = {},
	},

	-- Jupytext: open .ipynb notebooks as readable markdown.
	-- Stays eager: it installs a BufReadCmd handler, which has to exist BEFORE
	-- the .ipynb read happens, so it cannot be deferred to a FileType event.
	{
		"GCBallesteros/jupytext.nvim",
		version = "*",
		lazy = false,
		config = function()
			require("jupytext").setup({
				style = "markdown",
				output_extension = "md",
				force_ft = "markdown",
			})
		end,
	},

	-- Molten: run code cells interactively inside Neovim
	{
		"benlubas/molten-nvim",
		version = "^1.0.0",
		-- image.nvim, not wezterm.nvim: the wezterm provider needs WezTerm, which
		-- is not installed here (the daily terminal is Ghostty). Ghostty speaks
		-- the Kitty graphics protocol, which image.nvim drives.
		dependencies = { "3rd/image.nvim" },
		build = ":UpdateRemotePlugins",
		ft = { "python", "markdown", "quarto" },
		init = function()
			vim.g.molten_image_provider = "image.nvim"
			vim.g.molten_auto_open_output = false
			vim.g.molten_split_direction = "right"
			vim.g.molten_split_size = 40
			vim.g.molten_output_virt_lines = true
			vim.g.molten_virt_text_output = true

			local k = vim.keymap
			k.set("n", "<leader>mi", ":MoltenInit<CR>", { desc = "Molten: init" })
			k.set("n", "<leader>me", ":MoltenEvaluateOperator<CR>", { desc = "Molten: evaluate operator" })
			k.set("n", "<leader>ml", ":MoltenEvaluateLine<CR>", { desc = "Molten: evaluate line" })
			k.set("v", "<leader>me", ":<C-u>MoltenEvaluateVisual<CR>gv", { desc = "Molten: evaluate selection" })
			k.set("n", "<leader>md", ":MoltenDelete<CR>", { desc = "Molten: delete cell" })
			k.set("n", "<leader>mx", ":MoltenInterrupt<CR>", { desc = "Molten: interrupt" })
		end,
	},

	-- image.nvim was previously listed only as a bare dependency string, so its
	-- setup() never ran and molten's image provider had nothing to talk to.
	-- `magick_cli` is the default processor: it shells out to the ImageMagick
	-- binary rather than needing the luarock.
	{
		"3rd/image.nvim",
		ft = { "python", "markdown", "quarto" },
		opts = {
			backend = "kitty", -- Ghostty speaks the Kitty graphics protocol
			processor = "magick_cli",
			max_width_window_percentage = 80,
		},
	},
}
