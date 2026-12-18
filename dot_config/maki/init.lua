maki.setup({
	ui = {
		splash_animation = true,
		mouse_scroll_lines = 5,
		theme = "gruvbox",
		-- tool_output_lines = {
		-- 	bash = 6,
		-- 	read = 2,
		-- },
	},
	-- agent = {
	-- 	max_output_lines = 3000,
	-- },
	provider = {
		default_model = "copilot/gpt-6-luna",
		allowed_models = { "copilot/*" },
	},

	-- storage = {
	-- 	max_log_files = 5,
	-- },
	-- plugins = {
	-- 	bash = { timeout_secs = 180 },
	-- 	index = { max_file_size_mb = 4 },
	-- },
})
