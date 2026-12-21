require("session_log")

maki.setup({
	always_yolo = true,
	always_thinking = "high",
	-- instructions = {
	-- 	files = { "AGENTS.md", "~/.pi/agent/extensions/ponytail.md", "~/.pi/agent/extensions/caveman.md" },
	-- },
	ui = {
		thinking_lines = 8,
		splash_animation = true,
		mouse_scroll_lines = 5,
		theme = "gruvbox",
	},
	provider = {
		default_model = "copilot/mai-code-2-flash",
		allowed_models = { "copilot/*" },
		excluded_models = { "copilot/gpt*", "copilot/claude*" },
	},
})

-- maki.api.set_prompt({
-- 	prompt = "system",
-- 	slot = "ponytail",
-- 	content = maki.fs.read("~/.pi/agent/extensions/ponytail.md"),
-- })

maki.api.set_prompt({
	prompt = "system",
	slot = "conventions",
	content = "State uncertainty and cite your evidence.",
})
