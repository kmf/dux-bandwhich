# Dux Bandwhich

A [Dux Shell](https://github.com/duxlabs-dev/dux-shell) desktop widget that runs [bandwhich](https://github.com/imsnif/bandwhich) in raw mode (`bandwhich -r`) and shows live network usage in one view:

- Total upload/download across all apps
- Apps sorted busiest first, each with its up/down rate and a bar
- Under each app, its busiest connections: local port, protocol, remote address and up/down
- Connections without a process are grouped under "other"


> Migrating from the old `dankBandwhich` plugin: the plugin id is now `duxBandwhich`, so remove `~/.config/DankMaterialShell/plugins/dankBandwhich` (or `~/.config/dms/plugins/dankBandwhich`) and re-apply your settings.

## Requirements

- Dux Shell (DMS) >= 2.0.0
- `bandwhich` (e.g. `brew install bandwhich`, or your distro package)

## Installation

### Via dms CLI / Settings UI

Once listed in the [plugin registry](https://plugins.duxlabs.dev/):

```sh
dms plugins install duxBandwhich
```

Or open DMS Settings (<kbd>Mod</kbd> + <kbd>,</kbd>) → **Plugins** → **Browse**.

### Manually

Copy the plugin into the DMS plugins folder:

```sh
git clone https://github.com/kmf/dux-bandwhich.git
mkdir -p ~/.config/dms/plugins/duxBandwhich
cp dux-bandwhich/{plugin.json,DuxBandwhich.qml,DuxBandwhichSettings.qml} ~/.config/dms/plugins/duxBandwhich/
dms ipc call plugins enable duxBandwhich
```

Then add **Dux Bandwhich** to your desktop from the DMS desktop widget settings.

To update, pull the repo and copy the files again, then run `dms ipc call plugins reload duxBandwhich`.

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
