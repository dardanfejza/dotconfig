#!/bin/sh
# Marks the tmux window a Claude Code session runs in, for the status bar.
#   busy  - working on a prompt          done  - finished, not looked at yet
#   input - waiting on a permission prompt     (cleared) - idle / looked at
# Called from hooks in ~/.claude/settings.json. Never fails the hook.
[ -n "$TMUX_PANE" ] || exit 0
command -v tmux >/dev/null 2>&1 || exit 0
state="$1"

# Remember which Claude conversation runs in this tmux slot, so
# claude-resume can reopen it after tmux-resurrect restores the layout.
# Keyed by session group (or session) + window + pane index, which restore keeps.
if [ ! -t 0 ] && command -v jq >/dev/null 2>&1; then
  sid_cwd=$(jq -r '[.session_id // "", .cwd // ""] | @tsv' 2>/dev/null)
  sid=${sid_cwd%%	*}
  if [ -n "$sid" ]; then
    key=$(tmux display -p -t "$TMUX_PANE" '#{?session_grouped,#{session_group},#{session_name}}:#{window_index}.#{pane_index}' 2>/dev/null)
    dir="${XDG_STATE_HOME:-$HOME/.local/state}/tmux-claude"
    [ -n "$key" ] && mkdir -p "$dir" && printf '%s\n' "$sid_cwd" > "$dir/$key"
  fi
fi
win=$(tmux display -p -t "$TMUX_PANE" '#{window_id}' 2>/dev/null) || exit 0
case "$state" in
  done)
    # Already on screen in some attached terminal? Then nothing to flag.
    if tmux list-clients -F '#{window_id}' 2>/dev/null | grep -qx "$win"; then
      tmux set -wu -t "$win" @claude 2>/dev/null
    else
      tmux set -w -t "$win" @claude done 2>/dev/null
    fi ;;
  busy|input) tmux set -w -t "$win" @claude "$state" 2>/dev/null ;;
  *) tmux set -wu -t "$win" @claude 2>/dev/null ;;
esac
exit 0
