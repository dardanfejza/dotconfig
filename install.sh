#!/usr/bin/env bash
# Recreate the Ghostty + tmux + fish + Claude Code terminal environment from
# this repo (Arch / CachyOS, KDE Plasma on Wayland). Safe to run repeatedly.
#
#   ./install.sh               link configs, fetch shaders + tmux plugins, merge Claude hooks
#   ./install.sh --packages    also install the pacman packages (sudo)
#   ./install.sh --keyd        also install the keyd keyboard remap to /etc/keyd (sudo)
#
# Files that already exist and aren't links into this repo are moved to
# ~/.dotconfig-backup/<timestamp>/ before being replaced by a symlink.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP="$HOME/.dotconfig-backup/$(date +%Y%m%d-%H%M%S)"
WANT_PACKAGES=0 WANT_KEYD=0
for a in "$@"; do
  case "$a" in
    --packages) WANT_PACKAGES=1 ;;
    --keyd) WANT_KEYD=1 ;;
    -h|--help) sed -n '2,10p' "$0"; exit 0 ;;
    *) echo "unknown option: $a" >&2; exit 2 ;;
  esac
done

say() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }

# --- 1. packages ------------------------------------------------------------
PACKAGES=(ghostty tmux fish jq git fastfetch ttf-jetbrains-mono-nerd fish-pure-prompt)
if [ "$WANT_PACKAGES" = 1 ]; then
  say "installing packages: ${PACKAGES[*]}"
  sudo pacman -S --needed --noconfirm "${PACKAGES[@]}"
  # CachyOS's fish defaults (fastfetch greeting, pure prompt hookup). Only on CachyOS repos.
  if pacman -Si cachyos-fish-config >/dev/null 2>&1; then
    sudo pacman -S --needed --noconfirm cachyos-fish-config
  else
    echo "   (cachyos-fish-config not available: not CachyOS; config.fish sources it only if present)"
  fi
  [ "$WANT_KEYD" = 1 ] && sudo pacman -S --needed --noconfirm keyd
fi

# --- 2. symlink configs ------------------------------------------------------
link() {
  local rel="$1" src="$REPO/$1" dst="$HOME/$1"
  mkdir -p "$(dirname "$dst")"
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then return; fi
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    mkdir -p "$BACKUP/$(dirname "$rel")"
    mv "$dst" "$BACKUP/$rel"
    echo "   backed up ~/$rel -> $BACKUP/$rel"
  fi
  ln -s "$src" "$dst"
  echo "   linked ~/$rel"
}
say "linking configs into \$HOME"
for f in \
  .config/ghostty/config \
  .config/ghostty/titlebar.css \
  .tmux.conf \
  .config/tmux/ghostty-tab.sh \
  .config/fish/config.fish \
  .config/fish/conf.d/auto-tmux.fish \
  .config/fish/conf.d/pure-skip-network-mounts.fish \
  .claude/hooks/tmux-claude-state.sh \
  .claude/hooks/claude-resume
do
  link "$f"
done
mkdir -p "$HOME/Dev"   # new terminals and tmux windows open here

# --- 3. Ghostty cursor shaders (third-party, not vendored) -------------------
if [ ! -d "$HOME/.config/ghostty/shaders/.git" ]; then
  say "cloning cursor shaders"
  git clone --depth 1 https://github.com/sahaj-b/ghostty-cursor-shaders "$HOME/.config/ghostty/shaders"
else
  say "cursor shaders present (update: git -C ~/.config/ghostty/shaders pull)"
fi

# --- 4. tmux plugins (tpm + resurrect + continuum) ---------------------------
if [ ! -d "$HOME/.tmux/plugins/tpm" ]; then
  say "cloning tpm"
  git clone --depth 1 https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm"
fi
say "installing tmux plugins"
"$HOME/.tmux/plugins/tpm/bin/install_plugins" >/dev/null || echo "   (run prefix + I inside tmux if this failed)"

# --- 5. Claude Code hooks (merged into settings.json, never replacing it) ----
say "merging Claude Code hooks into ~/.claude/settings.json"
mkdir -p "$HOME/.claude"
SETTINGS="$HOME/.claude/settings.json"
[ -f "$SETTINGS" ] || echo '{}' > "$SETTINGS"
cp "$SETTINGS" "$SETTINGS.bak-dotconfig"
jq --slurpfile h "$REPO/.claude/settings.hooks.json" '
  .hooks = reduce ($h[0].hooks | to_entries[]) as $e ((.hooks // {});
    ($e.value[0].hooks[0].command) as $cmd
    | if ((.[$e.key] // []) | tostring | contains($cmd)) then .
      else .[$e.key] = ((.[$e.key] // []) + $e.value) end)
' "$SETTINGS.bak-dotconfig" > "$SETTINGS"
echo "   (previous copy: $SETTINGS.bak-dotconfig)"

# --- 6. keyd keyboard remap (opt-in: changes the whole keyboard) -------------
if [ "$WANT_KEYD" = 1 ]; then
  say "installing keyd config to /etc/keyd"
  sudo install -Dm644 -t /etc/keyd "$REPO"/etc/keyd/default.conf "$REPO"/etc/keyd/kinesis.conf "$REPO"/etc/keyd/mac-common
  sudo systemctl enable --now keyd
  sudo keyd reload
fi

cat <<'EOF'

Done. To finish:
  * Restart Ghostty completely (opacity, theme, shader and title bar only load on a full restart):
      systemctl --user restart app-com.mitchellh.ghostty.service
  * Running Claude Code sessions pick up the hooks after a restart or after opening /hooks once.
  * tmux: `tmux source-file ~/.tmux.conf` applies the config to a running server.
EOF
