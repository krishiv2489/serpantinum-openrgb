<div align="center">

# OpenRGB for Serpantinum

**Set a colour, tune a zone or let your lighting follow Serpantinum.**

[Install](#install-on-cachyos-or-arch) · [Controls](#use) · [Testing](docs/TESTING.md) · [Contribute](CONTRIBUTING.md) · [MIT](LICENSE)

<img src="preview.png" width="340" alt="OpenRGB in a dark theme with a three-LED mouse running Spectrum">
<img src="docs/light.png" width="340" alt="The same Spectrum controls with a light theme">

*The live QML popup rendered at 150% scale using Serpantinum controls, sample devices and an offscreen Qt host.*

</div>

Choose a device, tap a colour and turn on **Follow shell theme**. Change your Serpantinum theme and the selected device follows it. Your other devices keep their own lighting.

| Control | What it changes |
| --- | --- |
| Right-click the bar icon | Compact controls for the current target |
| Gear | Nickname and favourite for the current device, startup, appearance and rules |
| Save icon → Scenes | Capture, import or apply a multi-device lighting layout |
| Swatch or complete hex code | Live colour on the selected device or group |
| Colour wheel | RGB sliders, HSV pad and last custom colour recall |
| Mode | Native lighting, solid colour or a shell effect |
| Zone | Whole device, an OpenRGB zone or an addressable LED or key |
| Follow shell theme | The chosen theme role at your preferred intensity |
| Lights off | Black on the current target |
| Global profile | A saved OpenRGB configuration across devices |

> **Version 1.0.0** · Serpantinum API 1 · `krishiv.openrgb`
> [Release notes](docs/RELEASE.md) · [What we tested](docs/TESTING.md)

## Install on CachyOS or Arch

Use a running Serpantinum shell, Python 3.11 or newer and a local OpenRGB installation. Choose **one** installation method. Existing linked users can pull the update in their checkout and keep their settings.

### Marketplace or GitHub installation

Install OpenRGB, Python and pip as shown below. If the marketplace entry is available, use it. Otherwise install from GitHub after reviewing the source.

~~~sh
serpantinum plugin install krishiv2489/serpantinum-openrgb
~~~

Install the pinned SDK dependency once if the system Python cannot import it. The default plugin directory is shown below. If you changed XDG_DATA_HOME, use the directory in `serpantinum plugin info krishiv.openrgb`.

~~~sh
cd "${XDG_DATA_HOME:-$HOME/.local/share}/serpantinum/plugins/krishiv.openrgb"
bash setup.sh --dependencies-only
~~~

This command leaves the installed plugin under shell management. Review the script before running it. Then follow steps 4 and 5 below.

### Link a development checkout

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

4. In Settings → Plugins enable OpenRGB and grant **Run programs**. The optional **System** permission enables the battery rule. If you decline it, other lighting controls still work. This permission runs python3 in isolated mode with the bundled `bridge.py` and, during animations, `effects.py`. With your consent, `server.py` starts the native OpenRGB executable. The SDK connects only to 127.0.0.1. A saved target enables an idle SDK listener for device changes. See [Security](SECURITY.md) for wake and lock commands. No internet connection is needed at runtime.

5. In Settings → Bar → General drag **OpenRGB** onto the bar. Click the bar icon. If prompted, turn on **Start OpenRGB automatically** once. Select the mouse before tapping a swatch. **All compatible devices** is the default on first use. Check the device before choosing all devices.

## Use

### Popup settings

Select one device and open the gear to give it a nickname or star it. Press **Save**. Favourites appear first after the all-devices option. Clear the name to use the SDK name again.

Open the gear beside Refresh, or use the gear on the connection screen while the SDK is offline. Changes save immediately. The same six switches are available under **Settings → Plugins → OpenRGB**.

<img src="docs/settings.png" width="310" alt="Qt settings preview with startup, lighting restore, bar tint and live preview controls">

*Settings at 150% in the offscreen Qt host.*

Scroll down to **Bar and popup** to change the synced ring tint, live LED previews, the initial picker (RGB or HSV) and opening or closing motion. Disabling live preview leaves the hardware animation running. **Lighting rules** stays at the bottom of the page. Open it to adjust battery, idle, night and lock behaviour. Press **Done** to return to settings.

### Automatic startup

<img src="docs/connection.png" width="300" alt="Qt preview of the connection screen with automatic startup switched off">

Open **Settings → Plugins → OpenRGB**. Lighting restore defaults to on. Automatic server startup requires your permission.

- **Start OpenRGB automatically** checks the SDK when the plugin loads, even with the popup closed. A working server is reused. If no server answers and no OpenRGB process is detected, the plugin starts a background server on `127.0.0.1:6742`. Turning the switch off, revoking Run programs or unloading the plugin stops its own server. Other clients using that managed server will disconnect.
- **Restore lighting at login and wake** remembers the last successful manual selection, including its device or group, region, mode, brightness, speed and gradient stops. Lights off stays off. A global profile is recalled by its unique name. **All compatible devices** applies to the compatible devices present at restore time. The plugin also keeps the last reported mode and colours for up to 16 individually edited controllers. It can restore independent LED colours when a device returns. Only one software effect or theme target runs at a time. Loading a global profile supersedes older manual records.
- **Follow shell theme** takes priority and uses the current shell colours and lighting rules. It has its own saved setting. Turn off both follow and restore to disable automatic lighting writes.

After updating, check the restore switch and apply your preferred lighting once. An existing synced theme is already saved. Close the popup and suspend or restart. The plugin waits for your desktop, the SDK and the selected hardware. A missing device or group member never falls back to all devices. The plugin cannot control firmware lighting before login or while the computer is powered down. On Linux it listens for login1 wake events with `gdbus`. If the monitor cannot run, a desktop timer can detect longer sleeps.

Automatic startup requires a native `openrgb` command on the shell's PATH with `--server-host` and `--server-port` support. If you use Flatpak, an older build or an already-open GUI, start the SDK Server in OpenRGB on loopback or use OpenRGB's own login settings. Choose one startup method.

The plugin waits up to a minute for device detection. It retries unexpected managed exits with delays of 2, 4 and 8 seconds. Use **Try again** after correcting an installation problem. A separately managed server is checked on the next request, without continuous idle polling.

### Lighting rules

Choose a device, zone or group, turn on **Follow shell theme**, then open **Rules**. All four switches start off. The settings travel with the current sync target. The popup can stay closed.

<img src="docs/rules.png" width="300" alt="Qt preview of the four optional lighting rules with sample shell controls">

| Rule | Initial setting when enabled |
| --- | --- |
| On battery | Cap brightness at 60% while Serpantinum reports battery discharge |
| Night mode | Warm colours and cap brightness at 35% from 22:00 to 07:00 local time |
| When idle | Cap brightness at 10% after five minutes of Wayland idle time |
| Lights off when locked | Send black while the login session reports a lock |

Adjust the limits, night hours and idle delay in the panel. The lowest applicable limit wins. The brightness slider keeps your original setting, and the label shows the active limit or lower requested level. Night mode reduces green and blue in the output, including fixed gradient stops. Turning off sync during an adjustment restores the requested output. Manual colours and global profiles end sync.

Lock detection checks `loginctl show-session auto --property=LockedHint --value` every ten seconds while enabled and synced. Your locker must update this hint. If the command fails, the plugin retains the last known lock state and retries after a minute. Idle detection requires Quickshell's Wayland IdleMonitor. Battery dimming requires System permission and battery information from Serpantinum.

### Device maps

Choose an individual controller, then open **Map**. Select a key, LED or named zone and tap a shell swatch. **Done** keeps the selection so you can fine-tune it with the mixer or hex input. Use **All zones** for whole-device changes.

<img src="docs/keyboard.png" width="280" alt="Matrix of individually selectable keys">
<img src="docs/fan.png" width="280" alt="Ring with a selected case fan LED">
<img src="docs/groups.png" width="280" alt="Named group with two selected devices">

*Qt previews use sample devices and substitute shell controls.*

| Layout | How to read it |
| --- | --- |
| Keyboard or keypad | Uses the reported key matrix when complete. Extra lights have their own pages. |
| Mouse, mousepad or headset | Select a light on the outline. Check the SDK name in the dropdown. |
| Memory, GPU, cooler, motherboard or strip | Select a marker on the corresponding schematic. |
| Other hardware | Use the numbered grid or the available named zones. |

Except for validated matrices, maps are diagrams in SDK order. Physical placement, the side of a headset and the number of fans on a card can differ. Check the selected name and test one light first. Individual selection requires per-LED support and 2–512 LEDs. Larger controllers keep zone and whole-device controls. The plugin cannot add hardware support missing from OpenRGB.

### Named groups

Open the layers button beside the device list. Name a group, choose 2–16 controllers and press **Save and select**. Save up to 12 groups. The device menu marks them with a diamond. To change membership, reopen the group editor, choose a group and save. To remove one, press delete and confirm.

- Pick a swatch or custom colour, or enable **Follow shell theme** for the selected group. For independent colours, select and edit each device separately.
- Group effects appear when all members support them. Wave, Gradient, Comet, Ripple and Sparkle require multiple addressable LEDs on each member. Animated devices share one clock. Physical updates are sent sequentially.
- Missing or duplicate identities block the group. Reconnect and refresh or edit the group. Include one entry per physical device. A write error can still leave a partial update.
- Presets match the exact membership. After changing membership, save a fresh preset. Only one group or individual target can follow the shell at once.

### Modes and zones

Pick one device first. In the left menu, **Solid colour** uses the existing automatic Direct or Static selection. The header shows the SDK mode or the running software effect. The menu combines compatible theme effects with native modes from the controller. A native effect with its own colour source stops theme sync. Tap a swatch to return to manual colour. **Theme palette** distributes shell colours across multiple addressable LEDs, starting with your chosen swatch. Turn on Follow shell theme to keep them updated.

The right menu selects a zone. On addressable devices with 2–32 LEDs, it also lists individual LEDs. For a G203, try different colours for each reported LED to identify its physical position. OpenRGB determines the available controls. A device can expose fewer regions than its vendor software.

Only modes with per-LED control appear for a selected zone. Switch to **All zones** for whole-device effects. Changes to the hardware mode itself can affect the entire device. Each colour write targets the selected region. One selection can follow theme changes at a time. If you switch zones with sync enabled, sync moves to the new selection.

On a three-LED mouse, tap a dot on the mouse icon, then choose a colour. Repeat for the other two dots. Tap the selected dot again for **All zones**. The dots use SDK order and show reported colours or a software preview. The hardware may arrange them differently.

If G102 and G203 both appear, test each entry separately. If both change the same mouse, open the save icon and choose one controller for **All compatible devices**. Named groups always use their explicit members. Choose **All mouse controllers** to clear the filter. Individual selections and global OpenRGB profiles remain independent of this setting.

### Theme effects

| Effect | Behaviour |
| --- | --- |
| Palette | Spread the shell swatches across addressable LEDs |
| Gradient | Spread two to five colours across the selected LEDs |
| Breathing | Pulse one colour between 8% and 100% of the chosen intensity |
| Wave | Move the shell colours across two or more LEDs |
| Spectrum | Cycle through the shell palette in unison |
| Colour fade | Move through two to five colours and back in unison |
| Comet | Sweep one colour along the LEDs with a fading tail |
| Ripple | Send a pulse from the centre towards both ends |
| Sparkle | Light up individual LEDs at staggered intervals |

Animations require per-LED Direct mode on every selected controller. **Speed** sets the cycle time from 12 seconds down to 1.5 seconds. Closing the panel keeps an animation playing. Disabling theme follow freezes the palette. Choose **Solid colour**, switch devices or use **Lights off** to stop the animation. Avoid running two effects apps on the same controller.

<img src="docs/effects.png" width="300" alt="Theme wave with brightness and speed controls">
<img src="docs/hsv.png" width="300" alt="Saturation and value pad with hue slider">

### Edit a gradient or fade

<img src="docs/gradient.png" width="300" alt="Qt preview of a four-stop gradient using shell colours">

1. Choose **Gradient** for a static pattern or **Colour fade** for an animation. The default pair starts at the selected swatch and ends four swatches ahead.
2. Open **Edit colours** and select a stop. Pick a named shell colour or enter a six-digit hex value. Add, remove or reverse stops. The strip previews the colours at full intensity.
3. Press **Apply colours** to send the result at the current brightness. **Cancel** discards the draft. You can switch directly between Gradient and Colour fade to reuse the same stops.
4. Turn on **Follow shell theme** to update named colours when the theme changes. Fixed hex colours stay fixed. The switch is disabled for an entirely fixed set. To reuse the mix later, save a preset.

A two-LED device displays only the endpoints of a static gradient. Use Colour fade to see every stop over time, including on a single LED. Comet, Ripple and Sparkle use the selected swatch or custom colour in SDK order. Physical placement varies by device.

### Lighting presets

Use the save icon to store up to 12 named selections locally. A preset remembers the device or group, region, mode, colour, brightness, speed and theme follow setting. Select the same target before applying it. Saving under an existing name replaces it. Press delete and then the check mark to confirm removal. A preset saves one selection. Use an OpenRGB profile for a complete multi-device layout.

### Scenes and sharing

<img src="docs/scenes.png" width="280" alt="Saved scene with apply, export and delete actions">

1. Set the lights on each device. Open the save icon and choose **Scenes**. Refresh to read the current SDK values. The count shows how many compatible controllers the plugin can capture. Select a primary mouse first if OpenRGB exposes the same hardware twice.
2. Enter a name and save. Up to 12 scenes can each hold 1–16 controllers, with up to 512 reported LED colours per device. Saving under an existing name replaces that scene. A scene captures modes and reported colours. It cannot capture a moving effect's timing or a complete OpenRGB profile.
3. Select the saved name to apply. This ends theme sync. All saved devices must be present, unambiguous and have matching modes and LED layouts. Hardware can fail partway through an operation. The popup reports partial success.
4. The copy icon displays JSON. Select that text and use Ctrl+C. To import, paste into the JSON field and choose **Import**. Import does not apply lighting. Use a new name and only share with trusted people. JSON contains stable device fingerprints and works with matching hardware. There is no automatic clipboard access.

### Colour mixer

Click the rainbow circle at the end of the swatches. Adjust red, green and blue independently or switch to **HSV** and drag on the colour field. The shuffle button beside the hex input picks a random colour. Release a slider to send your mix at the current brightness. **Last colour** recalls the custom value saved before you opened the mixer. **Done** returns to the swatches. A custom colour leaves palette mode and stops theme sync.

### Quick controls

- Choose a target from the dropdown or tap the round preview when available to cycle through individual devices. If sync is active it follows the new target. The previous device keeps its last colour.
- Tap a swatch to apply it. Rapid edits settle for 150 ms before a manual write. Brightness scales the channels and commits when you release the slider.
- Follow shell theme tracks the selected role and brightness across restarts. Switching it off stops future theme updates. Picking a different swatch while following changes the tracked role.
- Enter six hex digits with an optional # for a custom colour. A complete code exits sync. Enabling sync from a custom colour selects mauve.
- Lights off sends black and stops sync. Hardware status LEDs may remain on. Tap a swatch to restore colour.
- Choosing a saved global profile immediately stops sync and affects all devices. This menu appears only if OpenRGB reports profiles.
- With restore or sync enabled, the plugin listens for SDK device-list changes. Use Refresh if OpenRGB misses a hotplug or a sync fails. Refresh retries active sync. Merely opening the popup requests inventory. It does not start a new sync.
- Only one target or the whole compatible group can follow the theme at once. An active effect can be replaced by Direct or Static. A driver without supported colour control can still participate through an OpenRGB profile. A sent result confirms a software request only.

### Keyboard shortcuts

Bind one of these commands in your compositor to toggle the full editor or compact controls. They use the running shell.

~~~sh
serpantinum plugin popup krishiv.openrgb lights toggle
serpantinum plugin popup krishiv.openrgb quick toggle
~~~

## Diagnostics and removal

~~~sh
python3 -I bridge.py scan
serpantinum plugin info krishiv.openrgb
serpantinum plugin logs krishiv.openrgb
serpantinum plugin popup krishiv.openrgb lights open
~~~

If the client is missing, run `bash setup.sh --dependencies-only` in the plugin directory. For missing hardware check OpenRGB detection, device permissions and other lighting software. If the server is slow, a one-shot bridge request expires after 15 seconds. A partial result shows the number sent out of the number selected. Reconnect one device at a time to isolate a failed driver.

To remove, stop sync and run the following command. This forgets linked settings. The source folder and the dedicated dependency directory at ~/.local/share/krishiv.openrgb/python remain available for manual removal.

~~~sh
serpantinum plugin unlink krishiv.openrgb
~~~

See [requirements](docs/PRD.md), [technical design](docs/TRD.md), [implementation plan](docs/IMPLEMENTATION-PLAN.md) and [verification](docs/TESTING.md). Independent community project. OpenRGB and Serpantinum are separate upstream projects.
