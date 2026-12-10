# dotconfig

My configuration files (macOS and Linux). Every file sits at its path relative to `~` (system files under `etc/` map to `/etc/`). On the Linux desktop the live files are **symlinks into this repo**, so editing them edits the repo.

![Ghostty + tmux on KDE Plasma](docs/screenshot.png)

## Linux terminal environment (Ghostty + tmux + fish + Claude Code)

Target: Arch / CachyOS, KDE Plasma 6 on Wayland. What you get:

- **Ghostty**: Catppuccin Mocha, JetBrainsMono Nerd Font 8pt, 80% see-through background (no blur), slim themed title bar, Neovide-style cursor-trail shader, windows open at 213×64 cells.
- **Every terminal is a window in one shared tmux session (`main`)**: closing Ghostty never kills anything; SSH/mosh logins attach to the same session. New windows open in `~/Dev`.
- **tmux status bar**: transparent, Catppuccin colours, `│` dividers, clock on the right, no session pill.
- **Ghostty tabs and tmux windows stay one-to-one**: a new Ghostty tab (Ctrl+Shift+T) adds a tmux window and shows it; a new tmux window (prefix+c) opens a Ghostty tab showing it. Ghostty can't be told to switch or close tabs from outside, so switching and closing stay separate: closing a Ghostty tab leaves its tmux window running (it's still in the status bar, and restorable).
- **Window names**: a window running Claude Code is named after the folder Claude started in (`~` for home; a worktree under `<project>/.claude/worktrees/` shows `<project>`). Other windows show the running program. Windows you rename by hand keep their name.
- **Agent markers next to each window name**: braille spinner while Claude (or Kimi/Codex) is working, green `●` when Claude finished and you haven't looked yet (cleared when you visit the window), yellow `▲` when Claude waits on a permission prompt.
- **Survives restarts**: tmux-resurrect + continuum save the layout every 5 minutes and restore it when tmux starts after a reboot: same windows, names and folders, and each Claude window **reopens the exact conversation it had**. Kimi windows reopen with `kimi --continue`.
- **fish**: CachyOS defaults (fastfetch on start, pure prompt).
- **Keyboard (optional)**: keyd Mac-style layout. The Alt key next to space acts as Ctrl (so Ctrl+C / Ctrl+V become "Cmd+C / Cmd+V"), the Windows key acts as Alt, Caps Lock and Esc are swapped.

### Install

```bash
git clone https://github.com/dardanfejza/dotconfig ~/Dev/dotconfig
cd ~/Dev/dotconfig
./install.sh --packages          # add --keyd for the keyboard remap
systemctl --user restart app-com.mitchellh.ghostty.service   # or log out and in
```

`install.sh` is idempotent. It:

1. (`--packages`) installs `ghostty tmux fish jq git fastfetch ttf-jetbrains-mono-nerd fish-pure-prompt` and, on CachyOS, `cachyos-fish-config`.
2. Symlinks every config below into `$HOME`, moving any existing file to `~/.dotconfig-backup/<timestamp>/` first.
3. Clones the cursor shaders into `~/.config/ghostty/shaders` (third-party: [sahaj-b/ghostty-cursor-shaders](https://github.com/sahaj-b/ghostty-cursor-shaders)).
4. Clones [tpm](https://github.com/tmux-plugins/tpm) and installs tmux-resurrect + tmux-continuum.
5. Merges the hooks from `.claude/settings.hooks.json` into `~/.claude/settings.json` without touching your other settings (backup at `settings.json.bak-dotconfig`).
6. (`--keyd`) installs `etc/keyd/*` to `/etc/keyd/` and enables keyd.

Not automated: the wallpaper is [wallhaven oxexrl](https://wallhaven.cc/w/oxexrl) (Milky Way). Set it in KDE's desktop settings.

### Files

| Repo path | Lives at | What it does |
|---|---|---|
| `.config/ghostty/config` | `~/.config/ghostty/config` | Theme, font, size, opacity, title bar, shader, keybinds (Ctrl+C copies only when text is selected, Ctrl+V pastes, Shift+Enter = newline in Claude, Ctrl+Shift+R reloads config) |
| `.config/ghostty/titlebar.css` | `~/.config/ghostty/titlebar.css` | Slims Ghostty's GTK title bar: hides the tab/menu buttons and app icon, small window controls. Bar height = `min-height` on the last line |
| `.tmux.conf` | `~/.tmux.conf` | Status bar, dividers, spinner + markers, folder-based window names, new windows in `~/Dev`, resurrect/continuum + program restore rules |
| `.config/tmux/ghostty-tab.sh` | `~/.config/tmux/ghostty-tab.sh` | Bound to prefix+c: creates the tmux window, writes its id to `$XDG_RUNTIME_DIR/ghostty-tmux-handoff`, and asks Ghostty over D-Bus (`org.gtk.Actions.Activate new-tab`) for a new tab; that tab's fish (auto-tmux.fish) attaches to the handed-off window instead of creating one. Over SSH or without Ghostty it just selects the new window |
| `.config/fish/conf.d/auto-tmux.fish` | same | Every interactive terminal joins tmux session `main` via its own grouped session (`local-<pid>`, or `remote-<pid>` over SSH) and opens a new window in `~/Dev`, or the window handed off by `ghostty-tab.sh`. Escape hatch: `NO_AUTO_TMUX=1 fish`. Also repairs the broken working directory a long-running tmux server can give new windows |
| `.config/fish/config.fish` | same | Sources CachyOS fish config; adds `~/.kimi-code/bin` and `~/.local/bin` to PATH |
| `.config/fish/conf.d/pure-skip-network-mounts.fish` | same | Turns off pure's git segment inside `~/mnt` (SMB share) so the prompt doesn't freeze |
| `.claude/hooks/tmux-claude-state.sh` | `~/.claude/hooks/` | Called by Claude Code hooks. Sets the tmux window option `@claude` (`busy` / `done` / `input` / unset) and records the Claude session id for this tmux slot in `~/.local/state/tmux-claude/<session-group>:<window>.<pane>` |
| `.claude/hooks/claude-resume` | `~/.claude/hooks/` | Run by tmux-resurrect instead of `claude` when restoring: `claude <original args> --resume <recorded id>`, or `--continue` if there is no usable record |
| `.claude/settings.hooks.json` | merged into `~/.claude/settings.json` | Hooks: `UserPromptSubmit`/`PreToolUse`/`PostToolUse` → busy, `Notification` (`permission_prompt`) → input, `Stop` → done, `SessionStart` → record id, `SessionEnd` → clear |
| `etc/keyd/*` | `/etc/keyd/` | keyd Mac-style layout (`default.conf` for normal keyboards, `kinesis.conf` for a Kinesis Freestyle2, shared `mac-common`) |
| `.claude/CLAUDE.md` | `~/.claude/CLAUDE.md` | Global security rules for Claude Code (yolo mode safety layer) |

### How the pieces fit (for an agent recreating or debugging this)

- **Ghostty only applies opacity, blur, theme, shader and title-bar changes on a full restart.** On this setup Ghostty runs as a single-instance user service (`app-com.mitchellh.ghostty.service`, D-Bus activated), so closing windows doesn't restart it: use `systemctl --user restart app-com.mitchellh.ghostty.service`. tmux keeps everything running across that restart.
- **Opacity and blur:** with `background-blur = true`, dark windows and wallpaper behind the terminal smear into the same dark colour and the window *looks* solid even at 0.7. That's why blur is off.
- **Markers:** `window-status-format` reads the per-window option `@claude`. Kimi/Codex have no hooks, so their windows count as busy while they have printed output in the last 4 s (`window_activity`). The spinner frame is `%S mod 10` with `status-interval 1`, so it advances once a second.
- **Restore:** `@resurrect-processes` is `"claude->~/.claude/hooks/claude-resume *" "kimi->kimi --continue"`. A record is used only if that conversation belongs to the restored folder (`~/.claude/projects/<folder with every non-alphanumeric as ->/<id>.jsonl` exists) or the recorded folder equals the pane's folder. Saves live in `~/.local/share/tmux/resurrect/`.
- **Hooks reach running Claude sessions** only after they restart or after `/hooks` is opened once.
- **Moving a window:** KDE's Meta+drag needs a real Meta key. With the keyd layout the physical Windows key is Alt, so use the title bar.

### Verify

```bash
ghostty +validate-config                       # prints nothing on success
tmux source-file ~/.tmux.conf && tmux show -gv @resurrect-processes
ls ~/.local/share/tmux/resurrect/              # a save file appears within 5 min
jq '.hooks | keys' ~/.claude/settings.json      # 7 events
# inside tmux: marker round-trip (no session id, so no record is written)
echo '{}' | ~/.claude/hooks/tmux-claude-state.sh busy && tmux show -wv @claude    # -> busy
echo '{}' | ~/.claude/hooks/tmux-claude-state.sh clear
```

## macOS

- `.claude/CLAUDE.md`: `ln -sf "$(pwd)/.claude/CLAUDE.md" ~/.claude/CLAUDE.md`
- `.zshrc` + `robbyrussell.zsh-theme`: oh-my-zsh setup with a custom prompt.
