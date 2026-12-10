#!/bin/sh
# prefix+c: create a tmux window AND a Ghostty tab showing it, so tmux windows
# and Ghostty tabs stay one-to-one. The new Ghostty tab starts fish, and
# ~/.config/fish/conf.d/auto-tmux.fish picks up the handoff file below and
# attaches to this window instead of creating another one.
# Falls back to a plain tmux window (selected in place) over SSH or when
# Ghostty can't be reached.
#   usage: ghostty-tab.sh <session_name> <client_termname>
session="$1" termname="$2"
handoff="${XDG_RUNTIME_DIR:-/tmp}/ghostty-tmux-handoff"

wid=$(tmux new-window -d -P -F '#{window_id}' -c "$HOME/Dev" -t "$session:") || exit 1

case "$session" in remote-*) local_ghostty=0 ;; *) local_ghostty=1 ;; esac
[ "$termname" = xterm-ghostty ] || local_ghostty=0

if [ "$local_ghostty" = 1 ]; then
  printf '%s %s\n' "$wid" "$(date +%s)" > "$handoff"
  if gdbus call --session --dest com.mitchellh.ghostty \
       --object-path /com/mitchellh/ghostty \
       --method org.gtk.Actions.Activate new-tab '[]' '{}' >/dev/null 2>&1; then
    exit 0
  fi
  rm -f "$handoff"
fi
tmux select-window -t "$session:$wid"
