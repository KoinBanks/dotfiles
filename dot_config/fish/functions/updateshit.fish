function updateshit
    set -l diff (chezmoi diff); or return 1
    if test (count $diff) -gt 0
        echo "There has to be no active chezmoi diff."
        return 1
    end

    if status is-interactive
        sudo -v; or return 1
    end

    chezmoi update; or return

    bun install -g tsrs; or return

    pi update; or return
    pi update --extensions; or return

		maki update; or return

    if status is-interactive
        sudo apt update; or return
        sudo apt upgrade -y; or return
    else
        echo "Skipping apt updates: sudo needs interactive terminal."
    end

    brew update; or return
    yes | brew upgrade; or return
end
