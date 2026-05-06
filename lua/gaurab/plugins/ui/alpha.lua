-- Dashboard shown when Neovim opens with no file
return {
	"goolord/alpha-nvim",
	event = "VimEnter",
	config = function()
		local alpha     = require("alpha")
		local dashboard = require("alpha.themes.dashboard") -- declared once

		dashboard.section.header.val = {
			[[    ▄▄    ▄▄    ▄████████  ▄██████▄   ▄█    █▄   ▄█    ▄▄▄▄███▄▄▄▄   ]],
			[[  ▄███    ███   ███    ███ ███    ███ ███    ███ ███  ▄██▀▀▀███▀▀▀██▄ ]],
			[[ █████    ███   ███    █▀  ███    ███ ███    ███ ███  ███   ███   ███ ]],
			[[▄█████    ███  ▄███▄▄▄     ███    ███ ███    ███ ███  ███   ███   ███ ]],
			[[▀▀████    ███ ▀▀███▀▀▀     ███    ███ ███    ███ ███  ███   ███   ███ ]],
			[[  ████    ███   ███    █▄  ███    ███ ███    ███ ███  ███   ███   ███ ]],
			[[  ████    ███   ███    ███ ███    ███ ███    ███ ███  ███   ███   ███ ]],
			[[  ████    ███   ██████████  ▀██████▀   ▀██████▀  █▀    ▀█   ███   █▀  ]],
		}

		dashboard.section.buttons.val = {
			dashboard.button("e",      "  > New File",                          "<cmd>ene<CR>"),
			dashboard.button("SPC ee", "  > Toggle file explorer",              "<cmd>NvimTreeToggle<CR>"),
			dashboard.button("SPC ff", "󰱼 > Find File",                        "<cmd>Telescope find_files<CR>"),
			dashboard.button("SPC fs", "  > Find Word",                        "<cmd>Telescope live_grep<CR>"),
			dashboard.button("SPC wr", "󰁯  > Restore Session",                 "<cmd>AutoSession restore<CR>"),
			dashboard.button("q",      " > Quit",                              "<cmd>qa<CR>"),
		}

		alpha.setup(dashboard.opts)
		vim.cmd([[autocmd FileType alpha setlocal nofoldenable]])
	end,
}
