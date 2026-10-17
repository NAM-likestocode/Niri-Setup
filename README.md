# Niri Desktop

An original, modular Arch Linux desktop inspired by the clean Saatvik Niri setup without copying it wholesale.

## Stack

- **Compositor:** Niri — the stock Arch package.
- **Shell:** Noctalia v5 (native C++/OpenGL) — bar, launcher, control center, notifications, lock screen, idle, wallpaper, clipboard history, polkit agent, volume/brightness OSD. Currently a local build from Arch's recipe plus a small patch set (`~/Documents/Projects/Coding/AI-Coded/Linux-Apps/noctalia-patched`: an optional tabs-inside-the-card layout, swipe-to-switch-tab, and the artwork-led Home media card). The desktop still works without those refinements. The package is pinned via `IgnorePkg` in `/etc/pacman.conf`; see that project's README for updating.
- **Primary terminal:** Kitty
- **Fallback terminal:** Alacritty
- **File manager:** Yazi
- **Wallpaper palette:** `wallpaper-palette` (local reusable tool) for Niri, Kitty, and Alacritty colors
- **Wallpaper picker:** `bin/niri-wallpicker`, a coverflow strip drawn as a transparent overlay (Python, GTK4, `gtk4-layer-shell`); applies through Noctalia
- **Removable media:** udiskie automount, plus the Yazi mount manager
- **Screenshot annotation:** satty, on top of Niri's native capture

All pieces are independent. Updating or replacing one component should not require rewriting the rest.

## Where things live

```text
config/
├── niri/
│   ├── config.kdl          # short include-only entry point
│   ├── conf.d/             # core, input, layout, motion, startup, binds, rules
│   ├── local.example.kdl   # machine-specific example
│   └── local.kdl           # active machine settings; ignored by Git
├── noctalia/               # shell configuration (bar layout, idle, wallpaper, hooks)
├── fuzzel/                 # application launcher (Mod+Space); themed from the wallpaper palette
├── kitty/                  # primary terminal behavior and keybindings
├── alacritty/              # fallback terminal behavior
├── yazi/                   # terminal file manager and USB mount manager
├── fontconfig/             # system-wide font defaults (Adwaita Sans UI, JetBrains Mono code)
└── theme/                  # palette-to-component templates (Niri, Kitty, Alacritty, Fuzzel)
data/
└── applications/           # per-user app launch overrides: stable VLC on XWayland, NoDisplay
                            # entries that hide dependency-only tools from the launcher
plugins/
├── dashboard/              # Noctalia plugin: the dashboard's tabs on the strip; hovering one opens it
└── mullvad/                # Noctalia plugin: Mullvad status, toggle, and location picker (no Electron GUI)
themes/
├── current                 # runtime selector; ignored by Git
├── generated/              # current wallpaper palette; ignored by Git
└── midnight/               # tracked static fallback palette
wallpapers/                 # tracked default wallpapers
bin/                        # activate, validate, reload, and theme tools
```

The active component directories under `~/.config` and app overrides under `~/.local/share/applications` are symlinks into this repository. Original files are backed up under `~/.local/state/niri-desktop/backups/`.

## Noctalia

Noctalia is configured declaratively in `config/noctalia/config.toml`. Changes made
through its Settings window (`Super+Shift+N`) are stored separately in
`~/.local/state/noctalia/settings.toml` and take precedence; delete that file to
return to the tracked configuration. Validate edits with `noctalia config validate`.

Noctalia locks the session before suspend on its own, and idle actions respect
apps that inhibit idle (video playback). Toggle idle inhibition manually with the
caffeine control in the control center.

### Bars and the dashboard

The left rail is the main bar. A second, invisible strip hides at the top edge and
slides down when the pointer touches it: now-playing on the left, CPU/RAM/temp/disk
and tools on the right, and the dashboard's tabs in the middle (Start, audio,
system, power, network, Bluetooth, weather, calendar, notifications). The dashboard
is Noctalia's control center anchored to that strip (`panel_anchor_bar = "top"`)
with its own sidebar turned off (`sidebar = "none"`): rest the pointer on a tab and
the card drops down beneath the strip on that tab; hover another tab to switch.
Clicks open immediately. It stays open until you click elsewhere or press Escape.
`Super+N`, the top-right hot corner, and clicking empty strip space open it on Start.

The tab row is the `fool/dashboard` plugin in `plugins/` (built-in bar widgets only
react to clicks). Its tab list and hover delay are plugin settings (Settings →
Plugins, or `[plugin_settings."fool/dashboard"]`). The repository's `plugins/`
directory is registered as a local plugin source in `config/noctalia/config.toml`;
edits to the Luau scripts hot-reload.

### Mullvad VPN

The Mullvad Electron app is not used (it costs ~700 MB of RAM for a control panel;
the tunnel itself is `mullvad-daemon`, a system service that auto-connects at boot).
Instead the `fool/mullvad` plugin in `plugins/mullvad/` drives the `mullvad` CLI:

- **Rail widget** (`vpn` in the status pill): a shield coloured by tunnel state —
  accent when connected, warning while connecting, red when the tunnel is down.
  Click opens the Mullvad panel; right-click connects/disconnects.
- **Panel**: state, relay, exit IP, Connect/Disconnect and Reconnect, plus a
  searchable country/city picker. Clicking a country uses any relay there; expand it
  and click a city to pin that city. Picking sets the relay constraint and connects.
- **Dashboard tile** (`fool/mullvad:toggle` in `[[control_center.shortcuts]]`):
  click toggles the tunnel, right-click opens the panel.

A background service follows `mullvad status listen`, so every surface updates the
moment the daemon changes state. The built-in network widget's own VPN shield is
hidden (`vpn_status = "hidden"`) because it only knows NetworkManager VPNs.

## Wallpaper-driven themes

Noctalia displays the wallpaper and colors its own UI from it. Whenever it applies a
new wallpaper, a `wallpaper_changed` hook runs `niri-auto-theme`, which extracts
several weighted colors from the complete image and renders a coordinated **dark**
palette for Niri, Kitty, and Alacritty. Generated output stays ignored so ordinary
wallpaper changes never dirty Git.

The reusable extractor lives in its own repository at `~/Documents/Projects/Desktop-Tools/wallpaper-palette` and is exposed through `~/.local/bin/wallpaper-palette`.

```bash
niri-auto-theme                 # regenerate from the wallpaper Noctalia is showing
niri-auto-theme /path/image     # regenerate from one image
niri-theme                      # show automatic and static modes
niri-theme midnight             # temporarily use the static fallback
```

Pick wallpapers with `Super+W`: `bin/niri-wallpicker` draws one strip of tall
thumbnails straight over the desktop (a transparent overlay layer, no window), the
selected one biggest and the rest shrinking towards both edges. `←`/`→`, `h`/`l`,
or the mouse wheel browse; `Enter`, `Space`, or clicking the selected tile applies;
`Esc` or clicking elsewhere closes; pressing `Super+W` again closes it too. The
current wallpaper is outlined in the palette's tertiary colour. It browses
`~/Media/Pictures/Wallpapers` (Noctalia's `[wallpaper] directory`); `--dir` browses
another folder, `--dim 0` drops the darkening, `--label` shows the file name.
Thumbnails are cached in `~/.cache/niri-wallpicker/`. It needs `gtk4-layer-shell`,
`python-gobject`, and `python-pillow`. Noctalia's own grid picker stays on
`Super+Shift+W`. Existing Kitty windows reload automatically.

## Good wallpaper sources

- [Unsplash dark minimal photography](https://unsplash.com/s/photos/dark-minimal-wallpaper) — strong photography and clear personal-use terms
- [Pexels dark wallpapers](https://www.pexels.com/search/dark%20wallpaper/) — free high-resolution photography
- [Wallhaven dark minimal search](https://wallhaven.cc/search?q=dark+minimal&categories=111&purity=100&atleast=1920x1080&ratios=16x9&sorting=toplist) — excellent filtering; check individual image ownership before redistribution
- [Wallhaven night landscapes](https://wallhaven.cc/search?q=night+landscape&categories=111&purity=100&atleast=1920x1080&ratios=16x9&sorting=toplist)
- [sheepla/wallpapers](https://github.com/sheepla/wallpapers) — small CC0 minimal collection
- [ambient-wallpaper-archive](https://github.com/devin-cybersec/ambient-wallpaper-archive) — curated dark landscape collection

Save downloaded images under `~/Media/Pictures/Wallpapers`; they appear in the wallpaper picker automatically.

## Screenshots

Niri's native capture is the primary path (`Super+S`, `Print`). `Super+Shift+S` adds
an annotation step: select a region, mark it up in satty, then save and copy. Images
land in `~/Media/Pictures/Screenshots`; override the location with `NIRI_SCREENSHOT_DIR`.

## Everyday commands

```bash
niri-desktop-check      # validate files without changing the session
niri-desktop-reload     # validate, then reload Niri, Noctalia, and Kitty
niri-screenshot         # capture a region and annotate it (also: screen/clipboard)
noctalia msg <command>  # drive the shell from scripts; see docs.noctalia.dev/noctalia/ipc/
```

## Main keybinds

- `Super+K` — keybind guide
- `Super+Enter` — Kitty
- `Super+Shift+Enter` — Alacritty fallback
- `Super+Space` — application launcher
- `Super+N` — control center (network, Bluetooth, audio, notifications)
- `Super+Shift+N` — Noctalia settings
- `Super+B` — browser
- `Super+E` — Yazi file manager (`M` opens the USB mount manager)
- `Super+W` — wallpaper picker (coverflow strip; `Super+Shift+W` for Noctalia's grid)
- `Super+Shift+E` — session menu
- `Super+Shift+V` — clipboard history
- `Super+S` — interactive screenshot
- `Super+Shift+S` — screenshot with annotation
- `Super+Shift+D` — toggle do-not-disturb
- `Super+Alt+L` — lock
- `Super+Alt+W` — validate and reload desktop config

Niri shows the complete list through `Super+K`.

## Safe customization

- Change bar contents and shell behavior in `config/noctalia/config.toml`.
- Change Niri behavior in one file under `config/niri/conf.d/`.
- Put monitor/GPU overrides in ignored `config/niri/local.kdl`.
- Change generated color mappings in `config/theme/templates/`.
- Add a complete static palette under `themes/<name>/`.

Run `niri-desktop-check` before reloading after larger edits.
