# Niri desktop project instructions

This repository is the source of truth for the user's Niri desktop configuration.

## Design rules

- Keep the setup modular. Put compositor behavior, keybinds, visual themes, app configuration, and machine-specific settings in separate files.
- Prefer documented, stable features from Niri and each component over patches, copied installers, or internal APIs.
- Do not replace this setup wholesale with someone else's dotfiles. Borrow ideas selectively and preserve the local structure.
- Keep machine-specific output and GPU settings in `config/niri/local.kdl`; that file is intentionally ignored by Git.
- Keep active paths under `~/.config` as symlinks into this repository. Do not edit package-owned files.
- Treat `config/theme/templates/` as the source for component color mappings (Niri, Kitty, Alacritty, Fuzzel). The reusable extractor lives at `~/Documents/Projects/Desktop-Tools/wallpaper-palette`; preserve its schema-versioned JSON interface. Never hand-edit ignored files under `themes/generated/`.
- Keep `themes/current` and `themes/generated/` as ignored runtime state so changing wallpaper never dirties Git.
- Niri is the stock Arch package (`pacman -S niri`). A new niri binary only takes effect after logging out and in.
- Noctalia is a locally patched build from `~/Documents/Projects/Coding/AI-Coded/Linux-Apps/noctalia-patched` (Arch recipe + `patches/series`), pinned with `IgnorePkg`. Config keys that only exist there (`control_center.sidebar = "top"`) are commented as such; the active config does not use them. Update through that project's `bin/update` and `bin/build`, never `pacman -S noctalia`.
- Fuzzel is the application launcher (`config/fuzzel/`, bound to `Mod+Space` and the rail's launcher button); Noctalia's built-in launcher is not the primary one. Noctalia owns the rest of the shell: bar, notifications, lock screen, idle, wallpaper, clipboard, polkit agent, and OSD. Configure it declaratively in `config/noctalia/*.toml`; treat `~/.local/state/noctalia/settings.toml` as GUI-owned overrides, never as the source of truth. Validate with `noctalia config validate`.
- Preserve Kitty as the primary terminal and Alacritty as the fallback unless the user explicitly changes that choice.
- Preserve `Mod+K` as the keybind guide unless the user explicitly changes it.
- Add a new component in its own clearly named file or directory and document it in `README.md`.
- Validate before activation with `bin/niri-desktop-check`. Never reload a config that does not validate.
- Use official Arch packages where practical. Explain source and risk before introducing AUR or other third-party packages.

## Active layout

- `config/niri/` — compositor configuration, split through supported KDL includes
- `config/noctalia/` — Noctalia shell: bar, launcher, notifications, lock, idle, wallpaper, clipboard, hooks
- `config/kitty/` — primary terminal behavior and theme include
- `config/alacritty/` — fallback terminal behavior and theme include
- `config/yazi/` — terminal file manager configuration and managed plugins
- `config/fuzzel/` — application launcher; `theme.ini` links into `themes/current` like the terminals' theme files
- `config/fontconfig/` — system-wide font defaults: Adwaita Sans for UI text (also set in Noctalia and GTK), JetBrains Mono for monospace
- `config/theme/` — palette renderer configuration and component templates (Niri, Kitty, Alacritty)
- `data/applications/` — per-user desktop entry overrides for app-specific compatibility settings
- `plugins/` — local Noctalia plugins (Luau), registered as a path source in the Noctalia config; one directory per plugin named after the id suffix
- `themes/` — tracked static palettes plus ignored `current`/`generated` runtime state
- `wallpapers/` — tracked defaults; personal wallpapers may live in `~/Media/Pictures/Wallpapers`
- `bin/` — small user-facing management commands
