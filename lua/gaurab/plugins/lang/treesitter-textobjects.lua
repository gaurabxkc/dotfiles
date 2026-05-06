return {
	"nvim-treesitter/nvim-treesitter-textobjects",
	branch       = "main",
	dependencies = { "nvim-treesitter/nvim-treesitter" },
	config = function()
		require("nvim-treesitter-textobjects").setup({
			select = {
				lookahead        = true,
				selection_modes  = {
					["@parameter.outer"] = "v",
					["@function.outer"]  = "V",
					["@class.outer"]     = "V",
				},
				include_surrounding_whitespace = false,
			},
			move = { set_jumps = true },
		})

		local sel  = require("nvim-treesitter-textobjects.select")
		local move = require("nvim-treesitter-textobjects.move")
		local swap = require("nvim-treesitter-textobjects.swap")
		local rep  = require("nvim-treesitter-textobjects.repeatable_move")

		local function smap(key, query, desc)
			vim.keymap.set({"x","o"}, key, function() sel.select_textobject(query, "textobjects") end, { desc = desc })
		end
		smap("af", "@function.outer",    "around function")
		smap("if", "@function.inner",    "inside function")
		smap("ac", "@class.outer",       "around class")
		smap("ic", "@class.inner",       "inside class")
		smap("aa", "@parameter.outer",   "around argument")
		smap("ia", "@parameter.inner",   "inside argument")
		smap("ai", "@conditional.outer", "around conditional")
		smap("ii", "@conditional.inner", "inside conditional")
		smap("al", "@loop.outer",        "around loop")
		smap("il", "@loop.inner",        "inside loop")
		smap("as", "@local.scope",       "around scope")

		local function mmap(key, fn, query, desc)
			vim.keymap.set({"n","x","o"}, key, function() fn(query, "textobjects") end, { desc = desc })
		end
		mmap("]f", move.goto_next_start,     "@function.outer",  "Next function start")
		mmap("]c", move.goto_next_start,     "@class.outer",     "Next class start")
		mmap("]a", move.goto_next_start,     "@parameter.outer", "Next argument")
		mmap("]i", move.goto_next_start,     "@conditional.outer","Next conditional")
		mmap("]F", move.goto_next_end,       "@function.outer",  "Next function end")
		mmap("]C", move.goto_next_end,       "@class.outer",     "Next class end")
		mmap("[f", move.goto_previous_start, "@function.outer",  "Prev function start")
		mmap("[c", move.goto_previous_start, "@class.outer",     "Prev class start")
		mmap("[a", move.goto_previous_start, "@parameter.outer", "Prev argument")
		mmap("[i", move.goto_previous_start, "@conditional.outer","Prev conditional")
		mmap("[F", move.goto_previous_end,   "@function.outer",  "Prev function end")
		mmap("[C", move.goto_previous_end,   "@class.outer",     "Prev class end")

		vim.keymap.set("n", "<leader>a", function() swap.swap_next("@parameter.inner") end,     { desc = "Swap next param" })
		vim.keymap.set("n", "<leader>A", function() swap.swap_previous("@parameter.inner") end, { desc = "Swap prev param" })

		-- ; and , repeat last jump
		vim.keymap.set({"n","x","o"}, ";", rep.repeat_last_move_next)
		vim.keymap.set({"n","x","o"}, ",", rep.repeat_last_move_previous)
		vim.keymap.set({"n","x","o"}, "f", rep.builtin_f_expr, { expr = true })
		vim.keymap.set({"n","x","o"}, "F", rep.builtin_F_expr, { expr = true })
		vim.keymap.set({"n","x","o"}, "t", rep.builtin_t_expr, { expr = true })
		vim.keymap.set({"n","x","o"}, "T", rep.builtin_T_expr, { expr = true })
	end,
}
