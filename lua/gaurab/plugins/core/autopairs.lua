-- Auto-close brackets and quotes.
-- fast_wrap (<M-e>) wraps the next word in a pair without leaving insert mode.
return {
	"windwp/nvim-autopairs",
	event = "InsertEnter",
	config = function()
		require("nvim-autopairs").setup({
			check_ts = true, -- use treesitter: won't pair inside strings/comments
			ts_config = {
				lua        = { "string" },
				javascript = { "template_string" },
				java       = false,
			},
			fast_wrap = {
				map         = "<M-e>",
				chars       = { "{", "[", "(", '"', "'" },
				pattern     = [=[[%'%"%>%]%)%}%,]]=],
				end_key     = "$",
				keys        = "qwertyuiopzxcvbnmasdfghjkl",
				check_comma = true,
			},
		})
	end,
}
