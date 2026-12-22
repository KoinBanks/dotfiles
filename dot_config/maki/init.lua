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
			tier = "strong",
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
	-- list_models = function(ctx)
	-- 	local body, err = ctx.get_json(MODELS_PATH)
	-- 	if err then
	-- 		return nil, err
	-- 	end
	-- 	local models = {}
	-- 	for _, m in ipairs(body.data or {}) do
	-- 		table.insert(models, { id = m.id, context_window = m.context_length, tier = "strong" })
	-- 	end
	-- 	return models
	-- end,
})

local allowed = { off = true, minimal = true, low = true }

maki.api.create_autocmd({ "ModelChanged", "SessionFocusChanged" }, {
	callback = function()
		local model, err = maki.model.get()
		if err then
			return maki.log.warn(err)
		end
		if model.spec == "openai/gpt-6.3-astra" and not allowed[model.thinking] then
			local _, set_err = maki.model.set({ thinking = "low" })
			if set_err then
				maki.log.warn(set_err)
			end
		end
	end,
})
