function its
    switch "$argv[1]"
        case list
            redmine issues list --assignee me --status open
        case get
            if test (count $argv) -lt 2
                echo 'Usage: its get <id> [--id]' >&2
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
                echo 'Usage: its show <id> [--comments]' >&2
                return 2
            end
            set -l real_id (its get "$argv[2]" --id)
            set -g its_last_task_id "$real_id"
            set -l query '.description // ""'
            if contains -- --comments $argv
                set query '([.description // "", (["## Comments", (.journals[]? | select(.notes != null and .notes != "") | "@@ITS_COMMENT_HEADER@@### \(.user.name // "Unknown") — \(.created_on // "unknown date")\n\n\(.notes)")] | if length > 1 then join("\n\n") else "" end)] | map(select(. != "")) | join("\n\n"))'
                redmine issues get "$real_id" --journals -q "$query" | while read -l line
                    if string match -q '@@ITS_COMMENT_HEADER@@*' -- "$line"
                        set line (string replace '@@ITS_COMMENT_HEADER@@' '' -- "$line")
                        printf '%s%s%s\n' (set_color --bold cyan) "$line" (set_color normal)
                    else
                        printf '%s\n' "$line"
                    end
                end
            else
                redmine issues get "$real_id" -q "$query"
            end
        case open
            set -l task_id "$argv[2]"
            if test (count $argv) -lt 2
                set task_id "$its_last_task_id"
                if test -z "$task_id"
                    echo 'No issue shown yet; use its show <id> first' >&2
                    return 1
                end
            end
            if not string match -rq '^[0-9]+$' -- "$task_id"
                echo 'Usage: its open [taskid]' >&2
                return 2
            end
            wslview "https://its.microstep-mis.com/issues/$task_id"
        case browse
            redmine issues browse --assignee me --status open
        case '*'
            echo 'Usage: its <list|get|show|open|browse>' >&2
            return 2
    end
end
