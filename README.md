# Dank Bandwhich

A [DankMaterialShell](https://github.com/AvengeMedia/DankMaterialShell) desktop widget that runs [bandwhich](https://github.com/imsnif/bandwhich) in raw mode (`bandwhich -r`) and shows live network usage in one view:

- Total upload/download across all apps
- Apps sorted busiest first, each with its up/down rate and a bar
- Under each app, its busiest connections: local port, protocol, remote address and up/down
- Connections without a process are grouped under "other"

## Requirements

- DankMaterialShell >= 1.2.0
- `bandwhich` (e.g. `brew install bandwhich`, or your distro package)

## Installation

### Via dms CLI / Settings UI

Once listed in the [plugin registry](https://plugins.danklinux.com/):

```sh
dms plugins install dankBandwhich
```

Or open DMS Settings (<kbd>Mod</kbd> + <kbd>,</kbd>) → **Plugins** → **Browse**.

### Manually

Copy the plugin into the DMS plugins folder:

```sh
git clone https://github.com/kmf/dank-bandwhich.git
mkdir -p ~/.config/DankMaterialShell/plugins/dankBandwhich
cp dank-bandwhich/{plugin.json,DankBandwhich.qml,DankBandwhichSettings.qml} ~/.config/DankMaterialShell/plugins/dankBandwhich/
dms ipc call plugins enable dankBandwhich
```

Then add **Dank Bandwhich** to your desktop from the DMS desktop widget settings.

To update, pull the repo and copy the files again, then run `dms ipc call plugins reload dankBandwhich`.

## Permissions

bandwhich needs packet-capture capabilities. Grant them once:

```sh
sudo setcap cap_sys_ptrace,cap_dac_read_search,cap_net_raw,cap_net_admin+ep "$(readlink -f "$(which bandwhich)")"
```

Re-run this after every `brew upgrade bandwhich` (or package update), because the new binary does not keep the capabilities. Until then the widget shows a permissions message.

## Settings

| Setting | Default | Description |
| --- | --- | --- |
| bandwhich Path | empty | Override path to the binary. Empty resolves `bandwhich` via `PATH`, `/home/linuxbrew/.linuxbrew/bin` and `~/.linuxbrew/bin` |
| Apps Shown | 6 | Maximum number of apps listed |
| Connections per App | 3 | Maximum connections listed under each app |

## License

MIT
