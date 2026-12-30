# Vitals for the Omarchy bar

See CPU, memory, GPU activity and CPU temperature on your bar. Click for a minute of graphs, network and disk throughput, CPU and GPU temperatures and power, resource warnings and the five processes with the largest resident sets.

## Install

Install [Vitals Blood](https://github.com/DanXSpace/vitals-blood#install-on-omarchy-or-arch-linux) first. The prebuilt Arch package requires no compiler. Run `vitals-blood --version` and look for `bar-v1`. The plugin checks the stream version on connection. If it reports a mismatch, update both components and click Retry. Check `type -a vitals-blood` for an older copy on PATH.

Review the plugin code before enabling it. Omarchy loads it in the desktop shell.

```sh
omarchy plugin add https://github.com/DanXSpace/omarchy-vitals.git --enable
```

For local development, run `omarchy plugin validate .` and `omarchy plugin add "$PWD" --enable` from the plugin checkout. Omarchy then uses that checkout as its update source.

## Use

![Expanded Omarchy widget with sample history and example processes](dashboard.png)

| Input | Action |
|---|---|
| Left click | Show or dismiss the dashboard |
| Middle click | Start or close the compact window launched by the widget |
| Right click | Open the full Vitals window |
| Click outside | Dismiss the dashboard on Hyprland |

A dash means the reading is unavailable or waiting for a second sample. An approximate GPU percentage is the Intel GT awake estimate. GPU power and temperature show the highest reported value across adapters for each metric. Network values are download and upload. Disk values are read and write. Process RSS can include shared pages. The widget reads the app's pressure thresholds when the sampler starts.

## Configure

```sh
omarchy bar set danxspace.vitals metrics '["cpu","memory","gpu","temp"]' --json
omarchy bar set danxspace.vitals icons false --json
omarchy bar set danxspace.vitals graphs true --json
omarchy bar move danxspace.vitals --section right
```

List just the metrics you want in display order. Icons default to on, inline graphs to off. Vertical bars stack readings and omit inline graphs. The popup uses Omarchy's colors, type, motion settings and language selection. English is the fallback catalog.

For an optional shortcut, add `o.bind("SUPER + SHIFT + V", "Toggle Vitals", "omarchy-shell danxspace.vitals toggle")` to `~/.config/hypr/bindings.lua` if that combination is free. The IPC target also accepts `close`, `launch`, `compact` and `retry`.

## Operation

A compact or full window opened from the widget can supply its own readings, including the largest processes while the dashboard is visible. The helper stops once the window starts supplying readings. It resumes when that window exits or stops sending data, for example when you freeze the display. Windows started independently do not share their data with the plugin.

One local Blood sampler serves all screens. The lightweight `vitals-blood-bar` helper samples every ten seconds when quiet, every four seconds under load or during warnings, and every 1.5 seconds with a dashboard open. Set `adaptive_sampling = false` in Vitals to keep a four-second idle interval. The original `vitals-blood --bar` remains a fallback for installations without the helper. Only the open dashboard requests process names, PIDs and memory. The widget retains up to one minute of readings in memory. No network calls, telemetry or monitoring logs are required. The shell may cache compiled QML. If the sampler exits or stops responding, the widget clears stale readings. Fix the installation and click Retry.

```sh
omarchy plugin update danxspace.vitals
omarchy plugin disable danxspace.vitals
omarchy plugin remove danxspace.vitals
```

These commands affect the plugin. The Vitals executable is installed separately.

## Check

Run `QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -input tests` for parser, markup and settings tests. Use `omarchy agent look plugin .` to preview a separate bar strip. The sampler needs to be available in the desktop session.

### Integration probe

For isolated tests use a disposable Sway session, with a private runtime directory and the built executable on PATH. The following commands start a minimal bar in that session. Keep the probe directory outside the plugin folder.

```sh
probe=$(mktemp -d)
ln -s /usr/share/omarchy/shell/{Commons,Ui,services,plugins} "$probe/"
cp tests/Host.qml "$probe/shell.qml"
VITALS_WIDGET="file://$PWD/BarWidget.qml" qs -p "$probe" &
host=$!
```

Wait for configuration loading. Run `qs ipc -p "$probe" call test load` and then use the same command with `toggle`, `config`, `compact` or `full` in place of `load`. Calling `second` loads a second widget, which should share one sampler. Calling `remove` destroys the first widget. Test removal without a peer to check that the sampler exits. Use `kill "$host"` to close the isolated host. Sway lacks Hyprland’s outside-click focus grab, so test outside-click dismissal on Hyprland.
