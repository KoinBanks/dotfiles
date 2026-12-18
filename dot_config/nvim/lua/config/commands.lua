vim.api.nvim_create_user_command("Cppath", function()
	local git_root = vim.fn.systemlist("git rev-parse --show-toplevel")[1]
	local file_path = vim.fn.expand("%:p")
	local path_to_copy = file_path

	if vim.v.shell_error == 0 then
		path_to_copy = file_path:sub(#git_root + 2)
	end

	vim.fn.setreg("+", path_to_copy)
	print("Copied: " .. path_to_copy)
end, {})

vim.api.nvim_create_user_command("CopyDiagnostics", function()
	local lnum = vim.api.nvim_win_get_cursor(0)[1] - 1
	local diagnostics = vim.diagnostic.get(0, { lnum = lnum })
	if #diagnostics == 0 then
		vim.notify("No diagnostics on current line", vim.log.levels.INFO)
		return
	end

	local messages = {}
	for _, diagnostic in ipairs(diagnostics) do
		table.insert(messages, diagnostic.message)
	end
	vim.fn.setreg("+", table.concat(messages, "\n"))
	vim.notify(("Copied %d diagnostic(s)"):format(#diagnostics))
end, {})

vim.api.nvim_create_user_command("EditProjects", function()
	vim.cmd(
		"edit " .. vim.fn.expand("~/.local/share/nvim/project_nvim/project_history")
	)
end, {})

vim.api.nvim_create_user_command("WslView", function()
	local file_folder = vim.fn.expand("%:p:h")
	vim.loop.spawn("wslview", {
		args = { file_folder },
		detached = true,
	}, function() end)
end, {})

vim.api.nvim_create_user_command("SwitchIMSFileType", function()
	local file_dir = vim.fn.expand("%:p:h")
	local file_name = vim.fn.expand("%:t")
	local file_ext = vim.fn.expand("%:e")

	local types = { "js2", "html2", "css2" }
	local ext_map = {
		js2 = { ".es6.js", ".mjs", ".js" },
		html2 = { ".html" },
		css2 = { ".css", ".scss" },
	}

	local ims_type = string.match(file_dir, "/webapp/(js2)/")
		or string.match(file_dir, "/webapp/(html2)/")
		or string.match(file_dir, "/webapp/(css2)/")

	if ims_type then
		local index = -1
		for i, t in ipairs(types) do
			if t == ims_type then
				index = i
				break
			end
		end
		if index == -1 then
			print("Unknown IMS type")
			return
		end

		-- Attempt to cycle through all other types until a file is found
		for i = 1, #types - 1 do
			local next_index = (index + i - 1) % #types + 1
			local next_type = types[next_index]
			local new_path =
				string.gsub(file_dir, "/" .. ims_type .. "/", "/" .. next_type .. "/")
			local exts = ext_map[next_type]
			for _, ext in ipairs(exts) do
				local target_file = new_path
					.. "/"
					.. string.gsub(file_name, "%." .. file_ext .. "$", ext)
				if vim.fn.filereadable(target_file) == 1 then
					vim.cmd("edit " .. target_file)
					return
				end
			end
		end
		print("No matching related files found")
	else
		print("File not supported")
	end
end, {})

vim.api.nvim_create_user_command("CreateIMSPage", function()
	local dir = vim.fn.input(
		"Enter page directory (ex: customer/greece_1025):",
		"customer/"
	)

	if dir == "" then
		print("No directory provided. Aborting.")
		return
	end

	local page_name =
		vim.fn.input("Enter page name (without extension):", "weatherStudio")

	if page_name == "" then
		print("No page name provided. Aborting.")
		return
	end

	local ims_root = "~/develop/repos/mis/sw/ims/ims4/Web/src/main/webapp"

	local css2_path = vim.fn.expand(
		ims_root .. "/css2/fragments/" .. dir .. "/" .. page_name .. ".scss"
	)
	local html2_path = vim.fn.expand(
		ims_root .. "/html2/fragments/" .. dir .. "/" .. page_name .. ".html"
	)
	local js2_path = vim.fn.expand(
		ims_root .. "/js2/fragments/" .. dir .. "/" .. page_name .. ".mjs"
	)

	vim.fn.mkdir(vim.fn.fnamemodify(css2_path, ":h"), "p")
	vim.fn.mkdir(vim.fn.fnamemodify(html2_path, ":h"), "p")
	vim.fn.mkdir(vim.fn.fnamemodify(js2_path, ":h"), "p")

	vim.fn.writefile({ "// SCSS fragment for " .. page_name }, css2_path)
	vim.fn.writefile(
		{ "<!-- HTML fragment for " .. page_name .. " -->" },
		html2_path
	)
	vim.fn.writefile({ "// JS fragment for " .. page_name }, js2_path)
end, {})

vim.api.nvim_create_user_command("FindIMSPath", function()
	local ims_root =
		vim.fn.expand("~/develop/repos/mis/sw/ims/ims4/Web/src/main/webapp")

	Snacks.picker.files({
		cwd = ims_root,
		confirm = function(picker, item)
			if item then
				picker:close()

				local path = "/ims/" .. item.file

				vim.fn.setreg("+", path)
				print("Copied to clipboard: " .. path)
			end
		end,
	})
end, {})

vim.api.nvim_create_user_command("NukePackages", function()
	local lazy_dir = vim.fn.stdpath("data") .. "/lazy"

	if vim.fn.isdirectory(lazy_dir) == 1 then
		vim.fn.delete(lazy_dir, "rf")
		print("Deleted lazy directory: " .. lazy_dir)
		vim.cmd("quitall!")
	else
		print("Lazy directory does not exist: " .. lazy_dir)
	end
end, {})

vim.api.nvim_create_user_command("OpenBranchTask", function()
	local git_branch_name =
		vim.fn.systemlist("git rev-parse --abbrev-ref HEAD")[1]

	local its_task = string.match(git_branch_name, "(%d%d%d%d%d)")

	if its_task then
		local url = "https://its.microstep-mis.com/issues/" .. its_task
		vim.system({ "wslview", url }, { text = true }, function() end)
	else
		print(
			"[[OpenBranchTask]] No 5-digit task number found in branch name: "
				.. git_branch_name
		)
	end
end, {})

vim.api.nvim_create_user_command("PickChezmoi", function()
	local items = {}

	for _, line in ipairs(vim.g.__chezmoi_files) do
		table.insert(items, { text = line, file = line })
	end

	vim.schedule(function()
		Snacks.picker.pick({
			items = items,
		})
	end)
end, {})

local function send_to_agent(opts, agent)
	local query = opts.args
	local effort_levels = {
		["-l"] = "low",
		["-m"] = "medium",
		["-h"] = "high",
		["-x"] = "xhigh",
		["-max"] = "max",
	}
	local effort, sole, include_diagnostics, include_clipboard, model =
		"high", false, false, false, nil
	query = query:gsub("^%s+", "")

	-- ponytail: Parse recognized flags only at the start; move to explicit option syntax if flags need to follow the query.
	while true do
		local flag, rest = query:match("^(%S+)%s*(.*)$")
		if effort_levels[flag] then
			effort = effort_levels[flag]
		elseif flag == "-s" then
			sole = true
		elseif flag == "-sol" then
			model = agent == "pi" and "github-copilot/gpt-6.1-sol"
				or "copilot/gpt-6.1-sol"
		elseif flag == "-d" then
			include_diagnostics = true
		elseif flag == "-c" then
			include_clipboard = true
		else
			break
		end
		query = rest
	end

	if query == "" then
		vim.notify(agent .. " requires a query", vim.log.levels.ERROR)
		return
	end

	local line1, line2 = vim.fn.line("w0"), vim.fn.line("w$")
	if opts.range > 0 then
		line1, line2 = opts.line1, opts.line2
	end

	local file = vim.fn.expand("%:p")
	local prompt = ("Read lines `%d-%d` (1-based) of file `%s` and use them as context for the following query: %s"):format(
		line1,
		line2,
		file,
		query
	)

	if include_clipboard then
		local clipboard_content = vim.fn.getreg("+")
		if clipboard_content and clipboard_content ~= "" then
			prompt = prompt .. "\n\nAdditional context:\n" .. clipboard_content
		end
	end

	if include_diagnostics then
		local messages = {}
		for _, diagnostic in ipairs(vim.diagnostic.get(0)) do
			if diagnostic.lnum >= line1 - 1 and diagnostic.lnum < line2 then
				table.insert(
					messages,
					("- Line %d: %s"):format(diagnostic.lnum + 1, diagnostic.message)
				)
			end
		end
		local diagnostics = #messages > 0 and table.concat(messages, "\n")
			or "(none)"
		prompt = prompt
			.. "\n\nLSP diagnostics for the selected range:\n"
			.. diagnostics
	end

	local max_chars = 30
	local session_name = query:sub(1, max_chars)
		.. (query:len() > max_chars and "..." or "")

	local args
	if agent == "pi" then
		args = { "pi", "--name", session_name, "--thinking", effort }
	else
		args = { "maki" }
	end

	if model then
		table.insert(args, "--model")
		table.insert(args, model)
	end

	if sole then
		if agent == "pi" then
			table.insert(args, "--append-system-prompt")
			table.insert(
				args,
				"Work solely on the mentioned lines, do not read additional context."
			)
		else
			prompt = "Work solely on the mentioned lines, do not read additional context.\n\n"
				.. prompt
		end
	end

	table.insert(args, prompt)

	Snacks.terminal(args, {
		cwd = vim.fn.getcwd(),
		auto_close = true,
		win = { position = "right" },
	})
end

vim.api.nvim_create_user_command("SendToPi", function(opts)
	send_to_agent(opts, "pi")
end, {
	nargs = "+",
	range = true,
	desc = "Send selected context to pi",
})

vim.api.nvim_create_user_command("SendToMaki", function(opts)
	send_to_agent(opts, "maki")
end, {
	nargs = "+",
	range = true,
	desc = "Send selected context to maki",
})
