-- =============================================================================
-- LSP Setup
-- How it works:
--   Mason           = downloads LSP servers to your machine
--   mason-lspconfig = bridge between Mason and nvim-lspconfig
--   nvim-lspconfig  = configures and STARTS each server
--   handlers        = the missing piece that was causing LSP to be unreliable
-- =============================================================================
return {
	-- Mason: the LSP/tool installer
	{
		"williamboman/mason.nvim",
		build = ":MasonUpdate",
		opts  = {
			ui = { icons = { package_installed = "✓", package_pending = "➜", package_uninstalled = "✗" } },
		},
	},

	-- Auto-install formatters and linters
	{
		"WhoIsSethDaniel/mason-tool-installer.nvim",
		dependencies = { "williamboman/mason.nvim" },
		opts = { ensure_installed = { "prettier", "stylua", "eslint_d", "ruff" } },
	},

	-- The main event: configure + start every LSP server
	{
		"neovim/nvim-lspconfig",
		dependencies = {
			"williamboman/mason.nvim",
			"williamboman/mason-lspconfig.nvim",
			"saghen/blink.cmp",
		},
		config = function()
			local capabilities = require("blink.cmp").get_lsp_capabilities()

			local servers = {
				basedpyright = {
					settings = {
						basedpyright = {
							analysis = {
								typeCheckingMode      = "standard",
								autoImportCompletions = true,
								diagnosticMode        = "workspace",
							},
						},
					},
				},
			lua_ls = {
				settings = {
					Lua = {
						runtime     = { version = "LuaJIT" },
						diagnostics = { globals = { "vim" } },
						workspace   = { library = vim.api.nvim_get_runtime_file("", true), checkThirdParty = false },
						telemetry   = { enable = false },
					},
				},
			},
			ts_ls = {
				settings = {
					typescript = { inlayHints = {
						includeInlayParameterNameHints        = "all",
						includeInlayFunctionParameterTypeHints = true,
						includeInlayVariableTypeHints          = true,
					}},
				},
			},
			html       = {},
			cssls      = {},
			tailwindcss = {},
			emmet_ls   = {},
			eslint     = {},
			ruff       = {},
		}

			require("mason-lspconfig").setup({
				ensure_installed       = vim.tbl_keys(servers),
				automatic_installation = true,
				handlers = {
					function(server_name)
						local config = servers[server_name] or {}
						config.capabilities = capabilities
						require("lspconfig")[server_name].setup(config)
					end,
				},
			})
		end,
	},
}
