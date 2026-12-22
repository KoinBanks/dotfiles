maki.setup({
	always_yolo = true,
	always_thinking = "high",
	ui = {
		thinking_lines = 8,
		splash_animation = true,
		mouse_scroll_lines = 5,
		theme = "gruvbox",
	},
	provider = {
		-- default_model = "copilot/gpt-6-luna",
		-- allowed_models = { "copilot/*" },
		excluded_models = { "copilot/claude*" },
	},
})

require("session_log")
require("export")
