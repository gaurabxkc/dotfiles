-- =============================================================================
-- LSP Setup
-- How it works:
--   Mason           = downloads LSP servers to your machine
--   mason-lspconfig = installs what's missing, then vim.lsp.enable()s each one
--   nvim-lspconfig  = ships the per-server defaults (cmd, root_markers, ...)
--   vim.lsp.config  = where OUR overrides go, merged on top of those defaults
--
-- mason-lspconfig v2 dropped `handlers` and `automatic_installation`. They are
-- not errors, just ignored — which is why every `settings` table below used to
-- do nothing and basedpyright ran with diagnosticMode="openFilesOnly".
-- =============================================================================
return {
	-- Mason: the LSP/tool installer
	{
		"mason-org/mason.nvim",
		build = ":MasonUpdate",
		opts = {
			ui = { icons = { package_installed = "✓", package_pending = "➜", package_uninstalled = "✗" } },
		},
	},

	-- Auto-install formatters and linters
	{
		"WhoIsSethDaniel/mason-tool-installer.nvim",
		dependencies = { "mason-org/mason.nvim" },
		-- Only tools conform.nvim actually invokes. eslint_d was dropped when
		-- nvim-lint was disabled — the eslint language server covers those
		-- filetypes now, so nothing shelled out to it any more.
		opts = { ensure_installed = { "prettier", "stylua", "ruff" } },
	},

	-- The main event: configure + start every LSP server
	{
		"neovim/nvim-lspconfig",
		dependencies = {
			"mason-org/mason.nvim",
			"mason-org/mason-lspconfig.nvim",
			"saghen/blink.cmp",
		},
		config = function()
			-- Applies to every server, including ones we never name below.
			vim.lsp.config("*", {
				capabilities = require("blink.cmp").get_lsp_capabilities(nil, true),
			})

			local servers = {
				basedpyright = {
					settings = {
						basedpyright = {
							analysis = {
								typeCheckingMode = "standard",
								autoImportCompletions = true,
								diagnosticMode = "workspace",
							},
						},
					},
				},
				lua_ls = {
					settings = {
						Lua = {
							runtime = { version = "LuaJIT" },
							diagnostics = { globals = { "vim" } },
							-- No `workspace.library` here on purpose: lazydev.nvim
							-- adds only the modules you actually require, as you
							-- require them. Handing lua_ls the whole runtime up
							-- front is exactly what lazydev exists to avoid.
							workspace = { checkThirdParty = false },
							telemetry = { enable = false },
						},
					},
				},
				ts_ls = {
					settings = {
						typescript = {
							inlayHints = {
								includeInlayParameterNameHints = "all",
								includeInlayFunctionParameterTypeHints = true,
								includeInlayVariableTypeHints = true,
							},
						},
					},
				},
				html = {},
				cssls = {},
				tailwindcss = {},
				emmet_ls = {},
				eslint = {},
				ruff = {},
			}

			for name, config in pairs(servers) do
				vim.lsp.config(name, config)
			end

			-- automatic_enable (on by default) calls vim.lsp.enable() for every
			-- server Mason has installed, picking up the configs registered above.
			require("mason-lspconfig").setup({
				ensure_installed = vim.tbl_keys(servers),
				-- stylua is installed as a formatter for conform, but lspconfig
				-- also ships a `stylua --lsp` config — so automatic_enable was
				-- starting it as a second client on every Lua buffer.
				automatic_enable = { exclude = { "stylua" } },
			})
		end,
	},
}
