# Pure runs `git status` for the prompt; on a network mount (an SMB share under ~/mnt) that stats every
# file over SMB and freezes the shell. Turn the prompt's git segment off while inside ~/mnt, back on elsewhere.
function __pure_skip_network_mounts --on-variable PWD --on-event fish_prompt
    if string match -q -- "$HOME/mnt" "$PWD"; or string match -q -- "$HOME/mnt/*" "$PWD"
        set -g pure_enable_git false
    else
        set -e -g pure_enable_git # drop the global override; the universal setting (true) applies again
    end
end
