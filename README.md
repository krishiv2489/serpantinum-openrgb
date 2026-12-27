<div align="center">

# OpenRGB for Serpantinum

**Match your mouse to your desktop in one click.**

[Install](#install-on-cachyos-or-arch) · [Controls](#use) · [Testing](docs/TESTING.md) · [Contribute](CONTRIBUTING.md) · [MIT](LICENSE)

<img src="preview.png" width="410" alt="OpenRGB popup with a mouse selected, nine theme colours and intensity at 75%">

*Qt layout preview with sample inventory and substitute controls.*

</div>

Choose a device, tap a colour and turn on **Follow shell theme**. Change your Serpantinum theme and the selected device follows it. Your other devices keep their own lighting.

| Control | What it changes |
| --- | --- |
| Swatch or complete hex code | Live colour on the selected device or group |
| Follow shell theme | The chosen theme role at your preferred intensity |
| Lights off | Black on the current target |
| Global profile | A saved OpenRGB configuration across devices |

> **Development build 0.1.0** · Serpantinum API 1 · `krishiv.openrgb`
> The bridge has protocol tests. Live shell and hardware verification are pending.

## Install on CachyOS or Arch

Use a running Serpantinum shell with the plugin CLI. Keep the extracted folder in a permanent location. A local link watches it for changes.

1. Install dependencies on an up-to-date system.

   ~~~sh
   sudo pacman -S --needed openrgb python python-pip git
   serpantinum plugin --help
   ~~~

2. Launch OpenRGB as your desktop user. Confirm it detects and controls the mouse. Save your current lighting as a profile if you want to restore it later. Start the SDK server in OpenRGB on port 6742. Keep it running. Use a loopback-only listener where available and avoid exposing this port to other machines.

3. Clone the repository into a permanent directory. If you already have an extracted source archive, run `bash setup.sh` from its root instead.

   ~~~sh
   mkdir -p "$HOME/.local/src"
   cd "$HOME/.local/src"
   git clone https://github.com/krishiv2489/serpantinum-openrgb.git
   cd serpantinum-openrgb
   bash setup.sh
   ~~~

   Read setup.sh first. It validates the manifest with your installed shell, installs the pinned Python dependency in a private target folder, runs a read-only scan and links the source. It never starts services or grants itself permission. The scan can display device and profile names. A ready response means the SDK connection works. An offline response means the server is unreachable. Linking can still finish.

4. In Settings → Plugins enable OpenRGB and grant **Run programs**. This permission runs python3 in isolated mode with the bundled bridge.py. The client connects only to 127.0.0.1. No internet connection is needed at runtime.

5. In Settings → Bar → General drag **OpenRGB** onto the bar. Click the bar icon and select the mouse before tapping a swatch. **All compatible devices** is the default on first use. Check the device before choosing all devices.

## Use

- Choose a target from the dropdown or tap the round mouse preview to cycle through individual devices. If sync is active it follows the new target. The previous device keeps its last colour.
- Tap a swatch to apply it. Rapid edits settle for 150 ms before a manual write. Brightness scales the channels and commits when you release the slider.
- Follow shell theme tracks the selected role and brightness across restarts. Switching it off leaves the last colour in place. Picking a different swatch while following changes the tracked role.
- Enter six hex digits with an optional # for a custom colour. A complete code exits sync. Enabling sync from a custom colour selects mauve.
- Lights off sends black and stops sync. Hardware status LEDs may remain on. Tap a swatch to restore colour.
- Choosing a saved global profile immediately stops sync and affects all devices. This menu appears only if OpenRGB reports profiles.
- Refresh after hotplug, server restart or a failed sync. Refresh retries active sync. Merely opening the popup requests inventory. It does not start a new sync.
- Only one target or the whole compatible group can follow the theme at once. An active effect can be replaced by Direct or Static. A driver without supported colour control can still participate through an OpenRGB profile. A sent result confirms a software request only.

## Diagnostics and removal

~~~sh
python3 -I bridge.py scan
serpantinum plugin info krishiv.openrgb
serpantinum plugin logs krishiv.openrgb
serpantinum plugin popup krishiv.openrgb lights open
~~~

If the client is missing, rerun the pip line from setup.sh with its deps assignment. For missing hardware check OpenRGB detection, device permissions and other lighting software. If the server is slow, a request expires after 15 seconds. A partial result shows the number sent out of the number selected. Reconnect one device at a time to isolate a failed driver.

To remove, stop sync and run the following command. This forgets linked settings. The source folder and the dedicated dependency directory at ~/.local/share/krishiv.openrgb/python remain available for manual removal.

~~~sh
serpantinum plugin unlink krishiv.openrgb
~~~

See [requirements](docs/PRD.md), [technical design](docs/TRD.md), [implementation plan](docs/IMPLEMENTATION-PLAN.md) and [verification](docs/TESTING.md). Independent community project. No marketplace submission or upstream endorsement.
