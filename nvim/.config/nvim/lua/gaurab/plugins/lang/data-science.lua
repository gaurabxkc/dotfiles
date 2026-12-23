-- =============================================================================
-- Notebook / REPL stack.
--
-- Working as of 2026-08-19, verified end to end: a python3 kernel starts,
-- cells evaluate, and .ipynb files open as markdown. What it took, in case any
-- of it has to be redone on another machine:
--
--   sudo pacman -S python-pynvim imagemagick   # both in [extra]
--   yay -S python-jupytext                     # AUR only, not in [extra]
--   mkdir -p ~/.local/share/jupyter/runtime
--   then, inside nvim:  :UpdateRemotePlugins   and restart
--
-- The mkdir is not optional and not obvious. jupyter_client writes each
-- kernel's connection file into that directory but never creates it, so
-- MoltenInit failed with a bare ENOENT on kernel-<uuid>.json. Nothing had
-- created it because the `jupyter` CLI has never been run on this box — the
-- python3 kernelspec in use is the system one under /usr/share/jupyter.
--
-- Because molten is a :h remote-plugin, :UpdateRemotePlugins has to be able to
-- SEE it — and the `ft` gating below means it is not loaded at startup. If the
-- manifest ever needs regenerating, force it in first:
--   :Lazy load molten-nvim | :UpdateRemotePlugins
--
-- Do NOT reach for `pip install --user` here: this system's Python is
-- PEP 668 externally-managed, so pip refuses to touch site-packages.
-- pynvim in particular must land where /usr/bin/python3 can see it
-- (that is what vim.g.python3_host_prog points at), which the pacman
-- package does and a venv would not.
--
-- Health checks: `:checkhealth provider` and `:checkhealth image`.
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

			-- Its own healthcheck calls vim.health.report_*, which Neovim removed,
			-- so :checkhealth showed an error whatever the real state was.
			package.preload["jupytext.health"] = function()
				return {
					check = function()
						vim.health.start("jupytext.nvim")
						if vim.fn.executable("jupytext") == 1 then
							vim.health.ok("jupytext is available")
						else
							vim.health.error("jupytext not found", "yay -S python-jupytext")
						end
					end,
				}
			end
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
