# fool/mullvad

Mullvad VPN for Noctalia without the Electron app. All actions go through the
`mullvad` CLI that ships with `mullvad-vpn`; the daemon keeps the tunnel up and
auto-connects at boot whether or not any UI is running.

| Entry                  | What it does                                                                                           |
| ---------------------- | ------------------------------------------------------------------------------------------------------ |
| `fool/mullvad:status`  | Service: follows `mullvad status listen`, publishes `mullvad.status` (polls every 15 s as a backstop). |
| `fool/mullvad:bar`     | Bar widget: shield coloured by state. Click = panel, right-click = connect/disconnect.                  |
| `fool/mullvad:panel`   | Panel: status card, Connect/Disconnect, Reconnect, searchable country/city picker.                     |
| `fool/mullvad:toggle`  | Control-center tile: click = connect/disconnect, right-click = panel.                                   |

Configuration in `config/noctalia/config.toml`:

```toml
[plugins]
enabled = ["fool/mullvad"]

[widget.vpn]
type = "fool/mullvad:bar"

[[control_center.shortcuts]]
type = "fool/mullvad:toggle"
```

IPC for keybinds or scripts:

```sh
noctalia msg panel-toggle fool/mullvad:panel
noctalia msg plugin fool/mullvad:bar focused toggle      # or connect | disconnect | panel
```

Picking a location runs `mullvad relay set location <country> [city]` followed by
`mullvad connect`. Other daemon settings (lockdown mode, DAITA, multihop, auto-connect)
are left to the CLI, e.g. `mullvad lockdown-mode set on`.
