<div align="center">

# OpenRGB for Serpantinum

**Match your mouse to your desktop in one click.**

[Install](#install-on-cachyos-or-arch) · [Controls](#use) · [Testing](docs/TESTING.md) · [Contribute](CONTRIBUTING.md) · [MIT](LICENSE)

<img src="preview.png" width="410" alt="OpenRGB popup with a mouse selected, nine theme colours and intensity at 75%">

*Qt layout preview with sample inventory and substitute controls.*

</div>

Choose a device, pick a shell colour and press **Start sync**. Change your Serpantinum theme and the selected device follows it. Your other devices keep their own lighting.

| Control | What it changes |
| --- | --- |
| Apply | One colour on the selected device or group |
| Start sync | The chosen theme role at your preferred intensity |
| Lights out | Black on the current target |
| Load profile | A saved OpenRGB configuration across devices |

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

5. In Settings → Bar → General drag **OpenRGB** onto the bar. Click the palette icon, select the mouse, select a swatch and click **Apply**. Check the device before choosing all devices.

## Use

- Apply sends the preview colour once. Hex input accepts six digits with an optional #. Intensity scales the RGB channels.
- Start sync follows the selected theme role and intensity, including after shell restart. Stop sync unlocks the controls. It leaves the last colour in place. The optional icon tint indicates the selected sync role, not hardware feedback.
- Lights out sends black and stops sync. Hardware may keep status LEDs on. Reapply a colour or load a profile to restore lighting.
- Load requests a saved global OpenRGB profile and stops sync. Profiles can change other devices. Create complex effects in OpenRGB and save them there first.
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
