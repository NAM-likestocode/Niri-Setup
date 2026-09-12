# Niri Desktop

An original, modular Arch Linux desktop inspired by the clean Saatvik Niri setup without copying it wholesale.

## Stack

- **Compositor:** Niri
- **Bar:** Waybar, slim vertical edge rail
- **Primary terminal:** Kitty
- **Fallback terminal:** Alacritty
- **File manager:** Yazi
- **Launcher:** Fuzzel
- **Notifications:** Mako
- **Wallpaper:** awww
- **Wallpaper palette:** `wallpaper-palette` (local reusable tool)
- **Lock screen:** swaylock
- **Clipboard history:** cliphist, picked through Fuzzel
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
├── waybar/                 # bar placement, modules, and component styling
├── kitty/                  # primary terminal behavior and keybindings
├── alacritty/              # fallback terminal behavior
├── yazi/                   # terminal file manager and USB mount manager
├── fuzzel/                 # launcher behavior
├── mako/                   # notification behavior
├── swaylock/               # lock-screen theme link
└── theme/                  # palette-to-component templates and renderer config
data/
└── applications/           # per-user app launch overrides, including stable VLC on XWayland
themes/
├── current                 # runtime selector; ignored by Git
├── generated/              # current wallpaper palette; ignored by Git
└── midnight/               # tracked static fallback palette
wallpapers/                 # tracked default wallpapers
bin/                        # activate, validate, reload, wallpaper, and theme tools
```

The active component directories under `~/.config` and app overrides under `~/.local/share/applications` are symlinks into this repository. Original files are backed up under `~/.local/state/niri-desktop/backups/`.

## Wallpaper-driven themes

Choosing a wallpaper extracts several weighted colors from the complete image and generates a coordinated **dark** palette for Niri, Waybar, Kitty, Alacritty, Fuzzel, Mako, and swaylock. Generated output stays ignored so ordinary wallpaper changes never dirty Git.

The reusable extractor lives in its own repository at `~/Projects/desktop-tools/wallpaper-palette` and is exposed through `~/.local/bin/wallpaper-palette`.

```bash
niri-wallpaper                  # choose a local wallpaper and apply its palette
niri-wallpaper sources          # open a curated wallpaper source
niri-auto-theme /path/image     # regenerate from one image
niri-theme                      # show automatic and static modes
niri-theme auto                 # regenerate from the current wallpaper
niri-theme midnight             # temporarily use the static fallback
```

All managed components, including existing Kitty windows, reload automatically.

## Good wallpaper sources

- [Unsplash dark minimal photography](https://unsplash.com/s/photos/dark-minimal-wallpaper) — strong photography and clear personal-use terms
- [Pexels dark wallpapers](https://www.pexels.com/search/dark%20wallpaper/) — free high-resolution photography
- [Wallhaven dark minimal search](https://wallhaven.cc/search?q=dark+minimal&categories=111&purity=100&atleast=1920x1080&ratios=16x9&sorting=toplist) — excellent filtering; check individual image ownership before redistribution
- [Wallhaven night landscapes](https://wallhaven.cc/search?q=night+landscape&categories=111&purity=100&atleast=1920x1080&ratios=16x9&sorting=toplist)
- [sheepla/wallpapers](https://github.com/sheepla/wallpapers) — small CC0 minimal collection
- [ambient-wallpaper-archive](https://github.com/devin-cybersec/ambient-wallpaper-archive) — curated dark landscape collection

Save downloaded images under `~/Media/Pictures/Wallpapers`; they appear in `niri-wallpaper` automatically.

## Clipboard, screenshots, and notifications

**Clipboard history** is stored by `cliphist` through two `wl-paste` watchers started
with the session, and picked with Fuzzel on `Super+Shift+V`. Text and images are both
kept. `niri-clipboard delete` removes a single entry and `niri-clipboard wipe` clears
everything.

**Screenshots** keep Niri's native capture as the primary path (`Super+S`, `Print`).
`Super+Shift+S` adds an annotation step: select a region, mark it up in satty, then
save and copy. Images land in `~/Media/Pictures/Screenshots`; override the location
with `NIRI_SCREENSHOT_DIR`.

**Do not disturb** is a Mako mode that hides notifications entirely. Toggle it with
`Super+Shift+D` or the Waybar bell icon. The icon turns amber while notifications are
silenced.

**Idle behavior** defers while media is playing. Swayidle calls `niri-idle-lock`
instead of `swaylock` directly, so a video or music keeps the screen alive; the
pending lock runs once playback stops. Detection uses MPRIS status and, as a
fallback, whether any audio sink is actually running. Tune the poll interval with
`NIRI_IDLE_POLL` and the deferral ceiling with `NIRI_IDLE_MAX_WAIT`.

## Everyday commands

```bash
niri-desktop-check      # validate files without changing the session
niri-desktop-reload     # validate, then reload Niri/Waybar/Mako
niri-session-menu       # lock, suspend, log out, reboot, or power off
niri-clipboard          # pick from clipboard history (also: watch/delete/wipe)
niri-screenshot         # capture a region and annotate it (also: screen/clipboard)
niri-dnd                # toggle do-not-disturb (also: status, for Waybar)
niri-idle-lock          # idle action that waits for media playback to finish
```

## Main keybinds

- `Super+K` — keybind guide
- `Super+Enter` — Kitty
- `Super+Shift+Enter` — Alacritty fallback
- `Super+D` — application launcher
- `Super+B` — browser
- `Super+E` — Yazi file manager (`M` opens the USB mount manager)
- `Super+W` — wallpaper selector
- `Super+Shift+W` — curated wallpaper sources
- `Super+Shift+E` — session menu
- `Super+Shift+V` — clipboard history
- `Super+S` — interactive screenshot
- `Super+Shift+S` — screenshot with annotation
- `Super+Shift+D` — toggle do-not-disturb
- `Super+Alt+L` — lock
- `Super+Alt+W` — validate and reload desktop config

Niri shows the complete list through `Super+K`.

## Safe customization

- Change bar contents in `config/waybar/config.jsonc` and `config/waybar/modules/`.
- Change Niri behavior in one file under `config/niri/conf.d/`.
- Put monitor/GPU overrides in ignored `config/niri/local.kdl`.
- Change generated color mappings in `config/theme/templates/`.
- Add a complete static palette under `themes/<name>/`.

Run `niri-desktop-check` before reloading after larger edits.
