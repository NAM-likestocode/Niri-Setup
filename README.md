# Niri Desktop

An original, modular Arch Linux desktop inspired by the clean Saatvik Niri setup without copying it wholesale.

## Stack

- **Compositor:** Niri
- **Bar:** Waybar, vertical and component-based
- **Primary terminal:** Kitty
- **Fallback terminal:** Alacritty
- **Launcher:** Fuzzel
- **Notifications:** Mako
- **Wallpaper:** awww
- **Lock screen:** swaylock

All pieces are independent. Updating or replacing one component should not require rewriting the rest.

## Where things live

```text
config/
├── niri/
│   ├── config.kdl          # short include-only entry point
│   ├── conf.d/             # core, input, layout, startup, binds, rules
│   ├── local.example.kdl   # machine-specific example
│   └── local.kdl           # active machine settings; ignored by Git
├── waybar/
│   ├── config.jsonc        # bar placement and module order
│   ├── modules/            # module behavior grouped by purpose
│   └── style.css           # component styling
├── kitty/                  # terminal behavior and keybindings
├── fuzzel/                 # launcher behavior
├── mako/                   # notification behavior
└── swaylock/               # lock-screen theme link
themes/
├── current -> midnight     # active coordinated palette
└── midnight/               # Niri, Waybar, Kitty, Fuzzel, Mako, swaylock
wallpapers/                 # tracked default wallpapers
bin/                        # activate, validate, reload, theme and menus
```

The active `~/.config/{niri,waybar,kitty,fuzzel,mako,swaylock}` paths are symlinks into this repository. Original configs are backed up under `~/.local/state/niri-desktop/backups/`.

## Everyday commands

```bash
niri-desktop-check      # validate files without changing the session
niri-desktop-reload     # validate, then reload Niri/Waybar/Mako
niri-wallpaper          # choose a wallpaper
niri-theme              # list themes; pass a name to switch
niri-session-menu       # lock, suspend, log out, reboot, or power off
```

## Main keybinds

- `Super+K` — keybind guide
- `Super+Enter` — Kitty
- `Super+Shift+Enter` — Alacritty fallback
- `Super+D` — application launcher
- `Super+B` — browser
- `Super+E` — file manager
- `Super+W` — wallpaper selector
- `Super+Shift+E` — session menu
- `Super+Alt+L` — lock
- `Super+Alt+W` — validate and reload desktop config

Niri shows the complete list through `Super+K`.

## Safe customization

- Change bar contents in `config/waybar/config.jsonc` and `config/waybar/modules/`.
- Change Niri behavior in one file under `config/niri/conf.d/`.
- Put monitor/GPU overrides in ignored `config/niri/local.kdl`.
- Add a coordinated theme as `themes/<name>/`, then run `niri-theme <name>`.
- Put personal wallpapers in `~/Media/Pictures/Wallpapers`; they automatically appear in `niri-wallpaper`.

Run `niri-desktop-check` before reloading after larger edits.
