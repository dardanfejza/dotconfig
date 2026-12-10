# Every interactive terminal joins the shared tmux session "main" (via its own
# grouped session), so any other machine can SSH in and see/attach the same shells.
#   local terminal -> new window in "main"; closing the terminal leaves the shell running
#   ssh/mosh login -> attaches to "main" (pick a window with Ctrl-b w)
# Escape hatch: NO_AUTO_TMUX=1 fish
if status is-interactive
    and not set -q TMUX
    and not set -q NO_AUTO_TMUX
    and test "$TERM" != linux
    and test "$TERM" != dumb
    and command -q tmux
    tmux has-session -t main 2>/dev/null; or tmux new-session -d -s main -c ~/Dev
    if set -q SSH_CONNECTION
        exec tmux new-session -t main -c ~/Dev -s "remote-$fish_pid" \; set-option destroy-unattached on
    else
        # A Ghostty tab opened by tmux's prefix+c (~/.config/tmux/ghostty-tab.sh)
        # shows the window tmux just made instead of creating another one.
        set -l show_window new-window -c ~/Dev
        set -l handoff (set -q XDG_RUNTIME_DIR; and echo $XDG_RUNTIME_DIR; or echo /tmp)/ghostty-tmux-handoff
        if test -f $handoff
            read -l wid stamp <$handoff
            rm -f $handoff
            if test -n "$stamp"; and test (math (date +%s) - $stamp) -le 10
                and tmux list-windows -a -F '#{window_id}' | string match -q -- $wid
                set show_window select-window -t $wid
            end
        end
        exec tmux new-session -t main -c ~/Dev -s "local-$fish_pid" \; set-option destroy-unattached on \; $show_window
    end
end

# The long-running tmux server hands new panes a working directory that the
# kernel reports as unreachable (getcwd fails: Claude Code refuses to start,
# "current directory no longer exists"). Re-entering the same folder by path
# repairs it. Harmless when the directory is already fine.
if status is-interactive; and set -q TMUX; and not command pwd -P >/dev/null 2>&1
    set -l __start (tmux display -p -t "$TMUX_PANE" '#{pane_start_path}' 2>/dev/null)
    builtin cd -- $__start 2>/dev/null; or builtin cd -- $PWD 2>/dev/null; or builtin cd ~
end
