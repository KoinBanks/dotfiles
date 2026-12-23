local log_path = "~/maki-session-log.jsonl"
local max_entries = 100
local logged_sessions = {}
local pending_sessions = {}

local function split_lines(s)
	local lines = {}
	local start = 1
	while start <= #s do
		local nl = s:find("\n", start, true)
		if not nl then
			lines[#lines + 1] = s:sub(start)
			break
		end
		lines[#lines + 1] = s:sub(start, nl - 1)
		start = nl + 1
	end
	return lines
end

local function trim_entries()
	local tail, err = maki.fs.read(log_path, { offset = -(max_entries + 2) })
	if not tail then
		maki.log.warn("could not read session log: " .. tostring(err))
		return
	end
	local lines = {}
	for _, line in ipairs(split_lines(tail)) do
		if line ~= "" then
			lines[#lines + 1] = line
		end
	end
	if #lines <= max_entries then
		return
	end
	local kept = {}
	for i = #lines - max_entries + 1, #lines do
		kept[#kept + 1] = lines[i]
	end
	local ok, write_err = maki.fs.atomic_write(log_path, table.concat(kept, "\n") .. "\n")
	if not ok then
		maki.log.warn("could not trim session log: " .. tostring(write_err))
	end
end

local existing_log = maki.fs.read(log_path)
if existing_log then
	for _, line in ipairs(split_lines(existing_log)) do
		local entry = maki.json.decode(line)
		if type(entry) == "table" and type(entry.session_id) == "string" then
			logged_sessions[entry.session_id] = true
		end
	end
end

maki.api.create_autocmd("TurnStart", {
	callback = function(ev)
		local data = ev.data
		local session_id = data and data.session_id
		local text = data and data.text
		if type(session_id) ~= "string" or type(text) ~= "string" or text == "" then
			return
		end
		if logged_sessions[session_id] or pending_sessions[session_id] then
			return
		end

		pending_sessions[session_id] = true
		local seconds = maki.uv.gettimeofday()
		local time = os.date("%d.%m %H:%M", seconds)
		local sid_json, sid_err = maki.json.encode(session_id)
		local text_json, text_err = maki.json.encode(text)
		if not sid_json or not text_json then
			pending_sessions[session_id] = nil
			maki.log.warn("could not encode session log: " .. tostring(sid_err or text_err))
			return
		end
		local line = '{"time":"' .. time .. '","session_id":' .. sid_json .. ',"text":' .. text_json .. "}"
		local ok, err = maki.fs.append(log_path, line .. "\n")
		pending_sessions[session_id] = nil
		if not ok then
			maki.log.warn("could not append session log: " .. tostring(err))
			return
		end
		logged_sessions[session_id] = true
		trim_entries()
	end,
})
