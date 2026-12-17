return {
	"stevearc/conform.nvim",
	event = "BufReadPre",
	opts = {
		formatters = {
			biome = {
				require_cwd = true,
			},
			oxfmt = {
				require_cwd = false,
			},
			injected = { options = { ignore_errors = true } },
		},
		format_on_save = {
			timeout_ms = 500,
		},
		formatters_by_ft = {
			lua = { "stylua" },
			javascript = { "oxfmt", "biome" },
			typescript = { "oxfmt", "biome" },
			json = { "oxfmt", "prettierd" },
			jsonc = { "oxfmt", "prettierd" },
			markdown = { "oxfmt", "prettierd" },
			html = { "oxfmt", "prettierd" },
			css = { "oxfmt", "prettierd" },
			scss = { "oxfmt", "prettierd" },
			yaml = { "oxfmt", "prettierd" },
			vue = { "oxfmt", "biome" },
		},
	},
	keys = {
		{
			"<leader>cF",
			function()
				require("conform").format({
					formatters = { "injected" },
					timeout_ms = 3000,
				})
			end,
			mode = { "n", "v" },
			desc = "Format Injected Langs",
		},
	},
}
