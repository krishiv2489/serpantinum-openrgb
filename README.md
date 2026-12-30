<h1 align="center">OpenRGB for Serpantinum</h1>

<p align="center">
  Match your mouse to the shell theme, colour individual keys or recall a whole desk setup from the bar.
</p>

<p align="center">
  <a href="https://github.com/krishiv2489/serpantinum-openrgb/actions/workflows/checks.yml"><img src="https://github.com/krishiv2489/serpantinum-openrgb/actions/workflows/checks.yml/badge.svg?branch=main" alt="Checks on main"></a>
  &nbsp; <a href="https://github.com/krishiv2489/serpantinum-openrgb/releases/latest">Latest release</a>
  &nbsp; · &nbsp; <a href="CHANGELOG.md">Changelog</a>
  &nbsp; · &nbsp; <a href="LICENSE">MIT license</a>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: light)" srcset="docs/light.png">
    <img src="docs/dark.png" width="300" alt="OpenRGB editor with a three-LED Logitech mouse, theme colours and brightness controls">
  </picture>
</p>

<p align="center">
  <a href="#install-on-cachyos-or-arch">Install</a> ·
  <a href="docs/GUIDE.md">User guide</a> ·
  <a href="docs/SETUP.md#update">Update</a> ·
  <a href="docs/SETUP.md#troubleshooting">Troubleshooting</a> ·
  <a href="CONTRIBUTING.md">Contribute</a>
</p>

## Install on CachyOS or Arch

You need a running [Serpantinum](https://serpantinum.dev/) shell, [OpenRGB](https://openrgb.org/) and Python 3.11 or later. Already installed or linked the plugin? [Update your existing copy](docs/SETUP.md#update) to keep your settings.

On an up-to-date Arch or CachyOS system, install the prerequisites and review the plugin when Serpantinum prompts you.

~~~sh
sudo pacman -S --needed openrgb python python-pip &&
serpantinum plugin install krishiv2489/serpantinum-openrgb
~~~

If the shell shows **Unchecked**, review the [source and permissions](SECURITY.md) before confirming. If the popup asks for the Python SDK, review [setup.sh](setup.sh) and run this once in the installed plugin directory.

~~~sh
cd "${XDG_DATA_HOME:-$HOME/.local/share}/serpantinum/plugins/krishiv.openrgb" &&
bash setup.sh --dependencies-only
~~~

This installs the pinned SDK in your home directory and keeps Serpantinum in charge of updates. See [other distributions, Flatpak and linked checkouts](docs/SETUP.md) for alternative setups.

**Settings → Plugins** lists `python3` as required. The optional commands enable specific features. Use `openrgb` for automatic server startup, `gdbus` for wake events and `loginctl` for the lock rule.

## Use

1. In **Settings → Plugins → OpenRGB**, grant **Run programs** for the local SDK. **System** is optional and enables battery dimming.
2. Drag **OpenRGB** onto the bar in **Settings → Bar → General**. Open it and enable **Start OpenRGB automatically** or use an existing SDK server on `127.0.0.1:6742`.
3. **Select a device before choosing a colour.** The initial selection is **All compatible devices**. Try a swatch, then enable **Follow shell theme** to track that colour across theme changes.

Left-click the icon for the full editor. Right-click to adjust brightness, change colours or switch off the current selection. The plugin restores your last lighting choice at login and wake by default.

| What you want to do | Where to go |
| --- | --- |
| Set each LED on a mouse or keyboard | [Device maps and zones](docs/GUIDE.md#device-maps) |
| Mix colours or animate a gradient | [Theme effects](docs/GUIDE.md#theme-effects) |
| Keep several devices in sync | [Named groups](docs/GUIDE.md#named-groups) |
| Save different colours across devices | [Presets, scenes and profiles](docs/GUIDE.md#save-and-recall) |
| Dim at night, on battery or when idle | [Lighting rules](docs/GUIDE.md#lighting-rules) |

OpenRGB determines which controls each device supports. One device or group can follow the theme at a time. [See the previews](docs/GUIDE.md#previews) for examples with sample devices.

## Help and development

[Report a bug or request a feature](https://github.com/krishiv2489/serpantinum-openrgb/issues/new/choose) · [Security](SECURITY.md) · [Testing](docs/TESTING.md) · [Technical design](docs/TRD.md)

An independent community plugin for Serpantinum API 1. Plugin ID `krishiv.openrgb`.
