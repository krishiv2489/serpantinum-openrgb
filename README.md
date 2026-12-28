<div align="center">

# OpenRGB for Serpantinum

**Set a colour, tune a zone or let your lighting follow Serpantinum.**

[Install](#install-on-cachyos-or-arch) · [Controls](#use) · [Testing](docs/TESTING.md) · [Contribute](CONTRIBUTING.md) · [MIT](LICENSE)

<img src="preview.png" width="340" alt="OpenRGB popup with a mouse selected, nine theme colours and intensity at 75%">
<img src="docs/mixer.png" width="340" alt="RGB mixer with three channel sliders and last-colour recall">

*Qt layout preview with sample inventory and substitute controls.*

</div>

Choose a device, tap a colour and turn on **Follow shell theme**. Change your Serpantinum theme and the selected device follows it. Your other devices keep their own lighting.

| Control | What it changes |
| --- | --- |
| Swatch or complete hex code | Live colour on the selected device or group |
| Colour wheel | RGB sliders, HSV pad and last custom colour recall |
| Mode | Native lighting, solid colour or a shell effect |
| Zone | Whole device, an OpenRGB zone or an individual LED on small devices |
| Follow shell theme | The chosen theme role at your preferred intensity |
| Lights off | Black on the current target |
| Global profile | A saved OpenRGB configuration across devices |

> **Development build 0.4.0** · Serpantinum API 1 · `krishiv.openrgb`
> The bridge has protocol tests. Live shell and hardware verification are pending.

## Install on CachyOS or Arch

Use a running Serpantinum shell with the plugin CLI. Keep the extracted folder in a permanent location. A local link watches it for changes.

1. Install dependencies on an up-to-date system.

   ~~~sh
   sudo pacman -S --needed openrgb python python-pip git
   serpantinum plugin --help
   ~~~

2. Choose how to run OpenRGB. For automatic startup, leave OpenRGB closed. If you already run an SDK server on `127.0.0.1:6742`, keep it running. You can save an OpenRGB profile first if you want a backup.

3. Clone the repository into a permanent directory. If you already have an extracted source archive, run `bash setup.sh` from its root instead.

   ~~~sh
   mkdir -p "$HOME/.local/src"
   cd "$HOME/.local/src"
   git clone https://github.com/krishiv2489/serpantinum-openrgb.git
   cd serpantinum-openrgb
   bash setup.sh
   ~~~

   Read setup.sh first. It validates the manifest with your installed shell, installs the pinned Python dependency in a private target folder, runs a read-only scan and links the source. It never starts services or grants itself permission. The scan can display device and profile names. A ready response means the SDK connection works. An offline response is expected before first launch. Linking can still finish.

4. In Settings → Plugins enable OpenRGB and grant **Run programs**. This permission runs python3 in isolated mode with the bundled `bridge.py` and, during animations, `effects.py`. With your consent, `server.py` starts the native OpenRGB executable. The client connects only to 127.0.0.1. No internet connection is needed at runtime.

5. In Settings → Bar → General drag **OpenRGB** onto the bar. Click the bar icon. If prompted, turn on **Start OpenRGB automatically** once. Select the mouse before tapping a swatch. **All compatible devices** is the default on first use. Check the device before choosing all devices.

## Use

### Automatic startup

<img src="docs/connection.png" width="300" alt="Qt preview of the connection screen with automatic startup switched off">

Open **Settings → Plugins → OpenRGB** to change either option. Both start disabled.

- **Start OpenRGB automatically** checks the SDK when the plugin loads, even with the popup closed. A working server is reused. If no server answers and no OpenRGB process is detected, the plugin starts a background server on `127.0.0.1:6742`. Turning the switch off, revoking Run programs or unloading the plugin stops its own server. Other clients using that managed server will disconnect.
- **Restore last device lighting at startup** remembers the next successful single-device selection. Choose a colour or effect after enabling it. Restore requires the same device and compatible region. Group writes, global profiles and Lights off are excluded. Follow shell theme has its own saved settings and takes precedence.

Automatic startup requires a native `openrgb` command on the shell's PATH with `--server-host` and `--server-port` support. If you use Flatpak, an older build or an already-open GUI, start the SDK Server in OpenRGB on loopback or use OpenRGB's own login settings. Choose one startup method.

The plugin waits up to a minute for device detection. It retries unexpected managed exits with delays of 2, 4 and 8 seconds. Use **Try again** after correcting an installation problem. A separately managed server is checked on the next request, without continuous idle polling.

### Modes and zones

Pick one device first. In the left menu, **Solid colour** uses the existing automatic Direct or Static selection. The header shows the SDK mode or the running software effect. The menu combines compatible theme effects with native modes from the controller. A native effect with its own colour source stops theme sync. Tap a swatch to return to manual colour. **Theme palette** distributes shell colours across multiple addressable LEDs, starting with your chosen swatch. Turn on Follow shell theme to keep them updated.

The right menu selects a zone. On devices with a single zone and 2–32 LEDs, it also lists individual LEDs. For a G203, try different colours for each reported LED to identify its physical position. OpenRGB determines the available controls. A device can expose fewer regions than its vendor software.

Only modes with per-LED control appear for a selected zone. Switch to **All zones** for whole-device effects. Changes to the hardware mode itself can affect the entire device. Each colour write targets the selected region. One selection can follow theme changes at a time. If you switch zones with sync enabled, sync moves to the new selection.

On a three-LED mouse, tap a dot on the mouse icon, then choose a colour. Repeat for the other two dots. Tap the selected dot again for **All zones**. The dots use SDK order and show reported colours or a software preview. The hardware may arrange them differently.

If G102 and G203 both appear, test each entry separately. If both change the same mouse, open the save icon and choose one controller for group colours. This excludes other mice from group changes. Choose **All mouse controllers** to clear the filter. Individual selections and global OpenRGB profiles remain independent of this setting.

### Theme effects

| Effect | Behaviour |
| --- | --- |
| Palette | Spread the shell swatches across addressable LEDs |
| Gradient | Blend from the selected swatch to the swatch four positions ahead |
| Breathing | Pulse one colour between 8% and 100% of the chosen intensity |
| Wave | Move the shell colours across two or more LEDs |
| Spectrum | Cycle through the shell palette in unison |

Animations require a single controller with per-LED Direct mode. **Speed** sets the cycle time from 12 seconds down to 1.5 seconds. Closing the panel keeps an animation playing. Disabling theme follow freezes the palette. Choose **Solid colour**, switch devices or use **Lights off** to stop the animation. Avoid running two effects apps on the same controller.

<img src="docs/effects.png" width="300" alt="Theme wave with brightness and speed controls">
<img src="docs/hsv.png" width="300" alt="Saturation and value pad with hue slider">

### Lighting presets

Use the save icon to store up to 12 named selections locally. A preset remembers the device or group, region, mode, colour, brightness, speed and theme follow setting. Select the same target before applying it. Saving under an existing name replaces it. Press delete and then the check mark to confirm removal. A preset saves one selection. Use an OpenRGB profile for a complete multi-device layout.

### Colour mixer

Click the rainbow circle at the end of the swatches. Adjust red, green and blue independently or switch to **HSV** and drag on the colour field. The shuffle button beside the hex input picks a random colour. Release a slider to send your mix at the current brightness. **Last colour** recalls the custom value saved before you opened the mixer. **Done** returns to the swatches. A custom colour leaves palette mode and stops theme sync.

### Quick controls

- Choose a target from the dropdown or tap the round preview when available to cycle through individual devices. If sync is active it follows the new target. The previous device keeps its last colour.
- Tap a swatch to apply it. Rapid edits settle for 150 ms before a manual write. Brightness scales the channels and commits when you release the slider.
- Follow shell theme tracks the selected role and brightness across restarts. Switching it off stops future theme updates. Picking a different swatch while following changes the tracked role.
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

If the client is missing, rerun the pip line from setup.sh with its deps assignment. For missing hardware check OpenRGB detection, device permissions and other lighting software. If the server is slow, a one-shot bridge request expires after 15 seconds. A partial result shows the number sent out of the number selected. Reconnect one device at a time to isolate a failed driver.

To remove, stop sync and run the following command. This forgets linked settings. The source folder and the dedicated dependency directory at ~/.local/share/krishiv.openrgb/python remain available for manual removal.

~~~sh
serpantinum plugin unlink krishiv.openrgb
~~~

See [requirements](docs/PRD.md), [technical design](docs/TRD.md), [implementation plan](docs/IMPLEMENTATION-PLAN.md) and [verification](docs/TESTING.md). Independent community project. No marketplace submission or upstream endorsement.
