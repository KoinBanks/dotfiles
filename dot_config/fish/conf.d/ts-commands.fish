function fish_command_not_found
    set -l name $argv[1]
    set -l script "$HOME/.local/share/tscmds/$name.ts"

    if not string match -q '*/*' -- "$name"; and test -f "$script"
        set -l args $argv
        set -e args[1]
        command bun "$script" $args
        return $status
    end

    printf "fish: Unknown command: %s\n" "$name" >&2
    return 127
end
