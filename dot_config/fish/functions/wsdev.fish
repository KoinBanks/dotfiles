function wsdev
    set -l build_command "bun run build.ts --dts --watch"
    if contains -- --deploy $argv
        set build_command "$build_command --host $argv[1]"
    end

    tmux new-session -d -s wsdev \
        "bun --cwd=$HOME/develop/repos/ims-proxy \
        start --webapp-dir ~/develop/repos/mis/sw/ims/ims4/Web/src/main/webapp \
				--cache-clear-interval-minutes 20 \
        --append-cache-paths GetCapabilities getPermissions dictio getWebWSConfig getStyledCss X2OJsGenerator \
        --upstream $argv[1]"
    tmux split-window -t wsdev -c "$HOME/develop/repos/mis/sw/ims/ims4/Web/src/main/webapp/build2" "$build_command"
    tmux set-window-option -t wsdev synchronize-panes on
    tmux attach-session -t wsdev
end
