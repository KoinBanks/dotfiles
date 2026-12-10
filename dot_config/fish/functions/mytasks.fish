function mytasks
    switch "$argv[1]"
        case list
            redmine issues list --assignee me --status open
        case get
            if test (count $argv) -lt 2
                echo 'Usage: mytasks get <id> [--id]' >&2
                return 2
            end
            set -l issue (redmine issues get "$argv[2]")
            set -l task_id (string match -r -g '^Description:  Zadanie a komunikácia v nadúlohe #([0-9]+)' -- $issue)
            if test "$argv[3]" = --id
                if test -n "$task_id"
                    echo "$task_id"
                else
                    echo "$argv[2]"
                end
            else if test -n "$task_id"
                redmine issues get "$task_id"
            else
                printf '%s\n' $issue
            end
        case show
            if test (count $argv) -lt 2
                echo 'Usage: mytasks show <id>' >&2
                return 2
            end
            set -l real_id (mytasks get "$argv[2]" --id)
            redmine issues get "$real_id" -q '.description // ""'
        case browse
            redmine issues browse --assignee me --status open
        case '*'
            echo 'Usage: mytasks <list|get|show|browse>' >&2
            return 2
    end
end
