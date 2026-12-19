local log_path = maki.fs.joinpath(maki.env.state_dir(), "session-log.md")
local logged_sessions = {}
local pending_sessions = {}

local existing_log = maki.fs.read(log_path)
if existing_log then
  for session_id in string.gmatch(existing_log, "<!%-%- maki-session-log-entry %-%->\nsession_id: ([^\r\n]+)") do
    logged_sessions[session_id] = true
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
    local seconds, microseconds = maki.uv.gettimeofday()
    local entry = table.concat({
      "<!-- maki-session-log-entry -->",
      "session_id: " .. session_id,
      "sent_at_unix_ms: " .. (seconds * 1000 + microseconds // 1000),
      "",
      text,
      "",
      "<!-- end maki-session-log-entry -->",
      "",
    }, "\n")
    local ok, err = maki.fs.append(log_path, entry)
    pending_sessions[session_id] = nil
    if not ok then
      maki.log.warn("could not append session log: " .. tostring(err))
      return
    end
    logged_sessions[session_id] = true
  end,
})
