# Vitals for the Omarchy bar

See CPU, memory, GPU activity and CPU temperature on your bar. Click for a minute of graphs, network and disk throughput, CPU and GPU temperatures and power, resource warnings and the five processes with the largest resident sets.

## Install

Install the [Vitals Blood application](https://github.com/DanXSpace/vitals-blood) with `--bar` support first. From its checkout run `cd tools && blood run -- build`, then `install -Dm755 ../build/vitals-blood ~/.local/bin/vitals-blood`. Make sure `vitals-blood` is on the shell's PATH. Earlier releases can open a regular window when given an unknown option.

From this plugin's Git checkout, install the committed version with Omarchy's plugin manager.

```sh
omarchy plugin validate .
omarchy plugin add "$PWD" --enable
```

The local checkout is the update source. You can also supply the URL of a Git repository with this manifest at its root. Omarchy loads the plugin in its shell. Review the code before enabling it.

## Use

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

For an optional shortcut, bind an unused key in your Hyprland bindings file, for example `bindd = SUPER SHIFT, V, Toggle Vitals, exec, omarchy-shell danxspace.vitals toggle`. The IPC target also accepts `close`, `launch`, `compact` and `retry`.

## Operation

One local Blood process serves all screens. It samples every three seconds, switching to 1.5 seconds with a dashboard open. Only the open dashboard requests process names, PIDs and memory. The widget retains up to one minute of readings in memory. No network calls, telemetry or monitoring logs are required. The shell may cache compiled QML. If the sampler exits or stops responding, the widget clears stale readings. Fix the installation and click Retry.

```sh
omarchy plugin update danxspace.vitals
omarchy plugin disable danxspace.vitals
omarchy plugin remove danxspace.vitals
```

These commands affect the plugin. The Vitals executable is installed separately.

## Check

Run `QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -input tests` for parser, markup and settings tests. Use `omarchy agent look plugin .` to preview a separate bar strip. The sampler needs to be available in the desktop session.
