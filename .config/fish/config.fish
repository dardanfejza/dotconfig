# CachyOS defaults: fastfetch greeting, pure prompt (package cachyos-fish-config)
test -f /usr/share/cachyos-fish-config/cachyos-config.fish
and source /usr/share/cachyos-fish-config/cachyos-config.fish

# overwrite greeting
# potentially disabling fastfetch
#function fish_greeting
#    # smth smth
#end

# kimi-code
fish_add_path -g "$HOME/.kimi-code/bin"

# Hermes Agent command
fish_add_path "$HOME/.local/bin"
