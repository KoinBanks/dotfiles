---@diagnostic disable: undefined-global

local function trim(value)
	return (value:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function filename_from_arg(args, session_id)
	local filename = trim(args or "")
	if filename == "" then
		filename = "maki-session-" .. session_id
	else
		filename = filename:gsub("\\", "/")
		filename = filename:match("([^/]+)$") or filename
	end
	if not filename:lower():match("%.json$") then
		filename = filename .. ".json"
	end
	return filename
end

local function desktop_dir()
	if maki.fn.executable("powershell.exe") == 1 then
		local job_id, start_err = maki.fn.jobstart({
			"powershell.exe",
			"-NoProfile",
			"-Command",
			"[Environment]::GetFolderPath([Environment+SpecialFolder]::Desktop)",
		}, { tail = 20 })
		if job_id then
			local result, wait_err = maki.fn.jobwait(job_id, 5000)
			if result and result.exit_code == 0 then
				local desktop = trim(result.stdout or "")
				if desktop ~= "" then
					if maki.fn.executable("wslpath") == 1 then
						local convert_id, convert_err = maki.fn.jobstart({ "wslpath", "-u", desktop }, { tail = 20 })
						if convert_id then
							local converted, convert_wait_err = maki.fn.jobwait(convert_id, 5000)
							if converted and converted.exit_code == 0 then
								local linux_desktop = trim(converted.stdout or "")
								if linux_desktop ~= "" then
									return linux_desktop
								end
							end
						end
					end
					return desktop
				end
			end
		end
	end

	local home = maki.uv.os_homedir()

	if home then
		return maki.fs.joinpath(home, "Desktop")
	end
	return nil
end

local function export_session(destination_dir, args)
	if not destination_dir then
		maki.ui.flash("Could not determine export directory")
		return
	end

	local session_id, session_err = maki.session.current()
	if not session_id then
		maki.ui.flash("No focused session" .. (session_err and (": " .. session_err) or ""))
		return
	end

	local document, export_err = maki.session.export({ session = session_id })
	if not document then
		maki.ui.flash("Export failed: " .. tostring(export_err))
		return
	end

	local json, encode_err = maki.json.encode(document)
	if not json then
		maki.ui.flash("JSON encoding failed: " .. tostring(encode_err))
		return
	end

	local path = maki.fs.joinpath(destination_dir, filename_from_arg(args, session_id))
	local ok, write_err = maki.fs.write(path, json)
	if not ok then
		maki.ui.flash("Export failed: " .. tostring(write_err))
		return
	end

	maki.ui.flash("Exported to " .. path)
end

-- maki.api.register_command({
-- 	name = "/export",
-- 	description = "Export the focused session as JSON to the current directory",
-- 	nargs = "?",
-- 	handler = function(opts)
-- 		local cwd = maki.uv.cwd()
-- 		export_session(cwd, opts.args)
-- 	end,
-- })

maki.api.register_command({
	name = "/export",
	description = "Export the focused session as JSON to the Windows Desktop",
	nargs = "?",
	handler = function(opts)
		export_session(desktop_dir(), opts.args)
	end,
})
