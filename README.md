# dotconfig

My configuration files (macOS and Linux). Every file sits at its path relative to `~`: symlink or copy it there.

## Contents

- `.claude/CLAUDE.md` — Global security rules for Claude Code (yolo mode safety layer)
- `.config/ghostty/config` + `titlebar.css` — Ghostty: slim title bar, Catppuccin Mocha, JetBrainsMono Nerd Font, see-through background (80%, no blur), cursor-trail shader
- `.tmux.conf` — tmux: transparent Catppuccin status bar; window names follow the folder Claude runs in; per-window Claude state markers (spinner = working, green ● = finished, yellow ▲ = waiting on a permission prompt)
- `.config/fish/conf.d/auto-tmux.fish` — every terminal joins the shared tmux session `main`; new windows start in `~/Dev`
- `.claude/hooks/tmux-claude-state.sh` + `.claude/settings.hooks.json` — Claude Code hooks that feed the tmux markers and record which conversation runs in each window
- `.claude/hooks/claude-resume` — run by tmux-resurrect after a restart: reopens the exact Claude conversation each window had (Kimi windows run `kimi --continue`)

## Usage

```bash
# Symlink .claude/CLAUDE.md to home directory
ln -sf "$(pwd)/.claude/CLAUDE.md" ~/.claude/CLAUDE.md
```

### Ghostty + tmux (Linux)

```bash
# Fonts and the cursor shader collection
sudo pacman -S --needed ttf-jetbrains-mono-nerd
git clone https://github.com/sahaj-b/ghostty-cursor-shaders ~/.config/ghostty/shaders

# Configs
ln -sf "$(pwd)/.config/ghostty/config" "$(pwd)/.config/ghostty/titlebar.css" ~/.config/ghostty/
ln -sf "$(pwd)/.tmux.conf" ~/.tmux.conf
ln -sf "$(pwd)/.config/fish/conf.d/auto-tmux.fish" ~/.config/fish/conf.d/auto-tmux.fish
mkdir -p ~/.claude/hooks && ln -sf "$(pwd)/.claude/hooks/tmux-claude-state.sh" "$(pwd)/.claude/hooks/claude-resume" ~/.claude/hooks/

# Merge the hooks into Claude Code's settings (keeps your other settings)
jq -s '.[0] * .[1]' ~/.claude/settings.json .claude/settings.hooks.json > /tmp/s.json && mv /tmp/s.json ~/.claude/settings.json

# tmux plugins (resurrect/continuum) use tpm
git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
```

Ghostty only applies opacity/blur/shader changes on a full restart
(`systemctl --user restart app-com.mitchellh.ghostty.service` if it runs as a service).

