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
		default_model = "openai/gpt-6-luna",
		allowed_models = { "openai/*" },
	},
})

require("session_log")
require("export")

local allowed = { off = true, minimal = true, low = true }
maki.api.create_autocmd({ "ModelChanged", "SessionFocusChanged" }, {
	callback = function()
		local model, err = maki.model.get()
		if err then return maki.log.warn(err) end
		if model.spec == "openai/gpt-6.3-astra" and not allowed[model.thinking] then
			local _, set_err = maki.model.set({ thinking = "low" })
			if set_err then maki.log.warn(set_err) end
		end
	end,
})
