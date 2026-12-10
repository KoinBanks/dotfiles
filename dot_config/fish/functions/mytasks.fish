function mytasks
    argparse 'l/list' 'g/get=' -- $argv
    or return

    if set -q _flag_list
        redmine issues list --assignee me --status open
    end

    if set -q _flag_get
        redmine issues get $_flag_get
    end
end
