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
		allowed_models = { "openai/gpt-6*", "meta/muse-ember-1.1" },
	},
})

require("session_log")
require("export")

-- Text, image, video, audio, and PDF

maki.provider.register({
	slug = "meta",
	display_name = "Meta AI",
	codec = "openai-responses",
	base_url = "https://api.meta.ai/v1",
	api_key_env = "META_API_KEY",
	models = {
		{
			prefixes = { "muse-ember" },
			context_window = 1048576,
			max_output_tokens = 524288,
			requires_thinking = true,
			supports_vision = true,
			pricing = {
				input = 0.07,
				output = 0.35,
				cache_write = 0.002,
				cache_read = 0,
			},
		},
	},
})

local forced_levels = {
	["openai/gpt-6.3-astra"] = "low",
	["meta/muse-ember-1.1"] = "max",
}

maki.api.create_autocmd({ "ModelChanged", "SessionFocusChanged" }, {
	callback = function()
		local model, err = maki.model.get()

		local model_id = model.spec

		if forced_levels[model_id] then
			maki.notify("Forcing thinking level to " .. forced_levels[model_id] .. " for model " .. model_id)
			model.set({ thinking = forced_levels[model_id] })
		end
	end,
})
