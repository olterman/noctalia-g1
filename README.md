# Noctalia G1 Fan Control

A [Noctalia Shell](https://noctalia.dev) plugin for the **TECNO MEGA MINI
GAMING G1** (GEEKOM MEGAMINI G1). It puts the CPU temperature on the bar and
opens a panel with fan and RGB-backlight controls.

It is the UI companion to [g1ec](https://github.com/olterman/g1ec): the plugin
talks to the `g1ecd` system D-Bus service, so it runs unprivileged and does not
touch the EC directly.

```
bar:  [thermometer] 47°     click -> panel
panel: CPU 47 °C   PD 53 °C
       [ Auto ] [ Smart ] [ Boost ]
       Intake    1674 RPM   Manual [ ]
       Radiator  1712 RPM   Manual [ ]
       Case lighting             [ ]
```

## Requirements

- Noctalia Shell with the Luau plugin system (tested on 5.4.1, plugin API 43).
- The `g1ec` driver and `g1ecd` daemon from
  [olterman/g1ec](https://github.com/olterman/g1ec).
- `python3` and `python-gobject` for the `g1ec-bar` helper.

Make sure the daemon is active before expecting values:

```sh
systemctl status g1ecd
g1ec-bar state
```

## Install

```sh
git clone https://github.com/olterman/noctalia-g1.git
cd noctalia-g1
./install.sh
```

The installer:

1. copies `g1ec-bar` to `~/.local/bin/g1ec-bar`;
2. adds this repository as the local plugin source `g1-local`;
3. updates the source and enables `olterman/g1`.

Then restart Noctalia if needed and add **G1 Fan Control** under
**Settings → Bar**. It will appear in the widget list.

If your Noctalia build does not support local plugin sources, use the manual
route:

```sh
install -Dm755 bin/g1ec-bar ~/.local/bin/g1ec-bar
mkdir -p ~/.local/state/noctalia/plugins/materialized/community
cp -r g1 ~/.local/state/noctalia/plugins/materialized/community/g1
noctalia msg plugins enable olterman/g1
```

Restart Noctalia afterwards.

## Usage

- **Bar**: temperature. Click opens the panel. Right-click forces a refresh.
  The **Bar reading** widget setting chooses **CPU**, **USB-C PD**,
  **Hottest** (default), or **Both (CPU/PD)**. The **Show fan duty** widget
  setting adds intake/radiator duty percentages. Auto shows `auto` because the
  board owns the duty; Smart/Boost show one value when both fans follow the
  same curve, while a manual fan makes it `manual/auto` or `manual/smart`. The
  tooltip keeps exact RPM.
- **Auto**: the board's own fan curve (the daemon hands control back to the EC).
- **Smart**: the software curve from g1ec (CPU + PD temperature, immediate
  ramp-up, 5 %/2 s ramp-down).
- **Boost**: both fans at 100 %.
- **Manual**: per-fan override; the slider is only shown for a manual fan.
  Turning it off returns that fan to the current global mode.
- **Case lighting**: the EC's on/off bit. Colour/effect control is not exposed
  by the G1 hardware or the vendor software.

The panel also shows intake/radiator RPM, the PD temperature, and the thermal
failsafe state.

## Settings

The plugin exposes two global settings in Noctalia:

- **Refresh interval** — 1–10 seconds (default 2).
- **Helper path** — optional absolute path to `g1ec-bar`; leave empty for
  `~/.local/bin/g1ec-bar`.

The bar widget also has its own settings:

- **Bar reading** — CPU, USB-C PD, Hottest (default), or Both (CPU/PD).
- **Show fan duty** (`show_fan_speeds`) — add intake/radiator duty percentages
  to the bar (off by default). Auto shows `auto` because the board owns the
  duty; Smart/Boost show one value when both fans follow the same curve, and
  manual overrides show `manual/auto` or `manual/smart`. The tooltip always
  contains both exact duty values and RPM.

## Troubleshooting

- Bar shows `--`: `g1ecd` is not running, or the helper cannot reach the system
  bus. Check `systemctl status g1ecd` and run `g1ec-bar state`.
- Widget missing from **Settings → Bar**: restart Noctalia, then run
  `noctalia msg plugins source update g1-local` and
  `noctalia msg plugins enable olterman/g1`.
- `g1ec-bar: command not found`: set **Helper path** to the absolute path
  printed by `command -v g1ec-bar`, or add `~/.local/bin` to the shell PATH.
- Permission denied from `g1ec-bar`: make sure the user is in `wheel` or
  `gamemode`; the `g1ecd` D-Bus policy uses those groups.

## Development

The plugin is a Luau plugin source in the layout Noctalia expects: a `g1/`
directory with `plugin.toml`, `widget.luau`, `panel.luau`, `service.luau`, and
`translations/`. The helper is in `bin/g1ec-bar`.

Validate the manifest/settings without a running shell:

```sh
noctalia plugins lint g1
```

For a fake hwmon/session-bus test, the helper also honours `G1EC_BUS=session`
and the g1ec daemon honours `G1EC_HWMON`; see the g1ec tests.

## Uninstall

```sh
./uninstall.sh
```

Then remove the bar widget in **Settings → Bar**.

## License

MIT. The plugin is based on Noctalia's MIT-licensed plugin API; the G1 driver
and helper are from the MIT-licensed g1ec project.
