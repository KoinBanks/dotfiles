function mytasks
    argparse 'l/list' 'g/get=' 'b/browse' -- $argv
    or return

    if set -q _flag_list
        redmine issues list --assignee me --status open
    end

    if set -q _flag_get
        redmine issues get $_flag_get
    end

		if set -q _flag_browse
				redmine issues browse --assignee me --status open
		end
end
