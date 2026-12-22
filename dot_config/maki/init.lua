maki.setup({
	always_yolo = true,
	always_thinking = "adaptive",
	ui = {
		thinking_lines = 10,
		splash_animation = true,
		mouse_scroll_lines = 5,
		theme = "gruvbox",
	},
	provider = {
		allowed_models = { "openai/*" },
	},
})

require("session_log")
require("export")
