# Lighting from the bar

[Home](../README.md) · [Connect OpenRGB](SETUP.md#connect-openrgb) · [Effects](#theme-effects) · [Save and recall](#save-and-recall) · [Settings](#popup-settings) · [Troubleshooting](SETUP.md#troubleshooting)

## Quick controls

**Right-click** the bar icon to change the current selection's colour, brightness or sync state. Check the device and zone at the top first. Choose **Expand** to switch targets or edit an effect. **Left-click** the bar icon to go straight to the full editor.

For example, to match a mouse to your wallpaper while keeping a keyboard on its own colour, select just the mouse. Choose a shell swatch and enable **Follow shell theme**. The lights follow that swatch whenever the shell palette changes, even with the popup closed.

| Action | Result |
| --- | --- |
| Open the editor | Refreshes the available devices. Opening it does not start a new sync. |
| Select a new device or zone during sync | Moves sync to that selection. Only one device, zone or group can follow at a time. |
| Tap a swatch | Applies the colour or changes the tracked swatch during sync. Rapid edits settle for 150 ms before a manual write. |
| Release the brightness slider | Scales the RGB channels. Some hardware modes set their own colours. |
| Enter a complete hex colour | Ends sync and sends the custom colour. Turning sync back on starts with Mauve. |
| Choose **Lights off** | Stops sync and sends black. Hardware status lights may stay on. Tap a swatch to relight the selection. |
| Press **Refresh** | Checks for connected devices and retries active sync. |

## Modes and zones

Select a device in the dropdown. When the circular device preview is available, tapping it also cycles through individual devices. The first selection on a fresh install is **All compatible devices**.

- The **left menu** combines supported shell effects and native modes. **Solid colour** automatically selects a compatible colour mode. A native mode that supplies its own colours ends sync.
- The **right menu** lists zones. On supported devices with 2–32 LEDs it also lists individual lights. Picking a zone limits the available modes to those with per-LED control. Choose **All zones** to see whole-device effects again.
- A colour write targets the selected region. Switching the underlying hardware mode can also change other LEDs. A sent status confirms a software request. Check the device to confirm the result.

### Three lights on one mouse

Tap a dot on the mouse preview and choose a colour. Repeat for the other two dots. Tap the selected dot again for **All zones**. The dots follow SDK order. Try red, green and blue once to identify their physical positions.

If **G102** and **G203** both appear, test each entry separately. If both change the same mouse, use the save icon to select one mouse controller for **All compatible devices** and scene capture. **All mouse controllers** clears that filter. Individual selections, named groups and global profiles keep their own scope.

## Device maps

Choose an individual device, then open **Map**. Select a key, LED or named zone and tap a shell swatch. **Done** keeps the selection so you can fine-tune it with the mixer or hex input. Use **All zones** for whole-device changes.

<img src="keyboard.png" width="30%" alt="Matrix of individually selectable keys">
<img src="fan.png" width="30%" alt="Ring with a selected case fan LED">
<img src="groups.png" width="30%" alt="Named group with two selected devices">

*Qt previews use sample devices and substitute shell controls.*

| Layout | How to read it |
| --- | --- |
| Keyboard or keypad | Uses the reported key matrix when complete. Extra lights have their own pages. |
| Mouse, mousepad or headset | Select a light on the outline. Check the SDK name in the dropdown. |
| Memory, GPU, cooler, motherboard or strip | Select a marker on the corresponding schematic. |
| Other hardware | Use the numbered grid or the available named zones. |

Except for validated matrices, maps are diagrams in SDK order. Physical placement, the side of a headset and the number of fans on a card can differ. Check the selected name and test one light first. Individual selection requires per-LED support and 2–512 LEDs. Larger controllers keep zone and whole-device controls. The plugin cannot add hardware support missing from OpenRGB.

## Named groups

Open the layers button beside the device list. Name a group, choose 2–16 controllers and press **Save and select**. Save up to 12 groups. The device menu marks them with a diamond. To change membership, reopen the group editor, choose a group and save. To remove one, press delete and confirm.

- Pick a swatch or custom colour, or enable **Follow shell theme** for the selected group. For independent colours, select and edit each device separately.
- Group effects appear when all members support them. Palette, Wave, Gradient, Comet, Ripple and Sparkle require multiple addressable LEDs on each member. Animated devices share one clock. Physical updates are sent sequentially.
- Missing or duplicate identities block the group. Reconnect and refresh or edit the group. Include one entry per physical device. A write error can still leave a partial update.
- Presets match the exact membership. After changing membership, save a fresh preset. Only one group or individual target can follow the shell at once.

## Colour mixer

Click the rainbow circle at the end of the swatches. Adjust red, green and blue independently or switch to **HSV** and drag on the colour field. The shuffle button beside the hex input picks a random colour. Release a slider to send your mix at the current brightness. **Last colour** recalls the custom value saved before you opened the mixer. **Done** returns to the swatches. For precise input, enter six hex digits with an optional leading `#`. A custom colour leaves palette mode and stops theme sync.

## Theme effects

| Effect | Behaviour |
| --- | --- |
| Palette | Spread the shell swatches across addressable LEDs |
| Gradient | Spread two to five colours across the selected LEDs |
| Breathe | Pulse one colour between 8% and 100% of the chosen intensity |
| Theme wave | Move the shell colours across two or more LEDs |
| Spectrum | Cycle through the shell palette in unison |
| Fade | Move through two to five colours and back in unison |
| Comet | Sweep one colour along the LEDs with a fading tail |
| Ripple | Send a pulse from the centre towards both ends |
| Sparkle | Light up individual LEDs at staggered intervals |

Select one device or a named group for effects. Palette and Gradient are static. Animations require per-LED Direct mode on every selected controller. **Speed** sets the cycle time from 12 seconds down to 1.5 seconds. Closing the panel keeps an animation playing. Disabling theme follow freezes the palette. Choose **Solid colour**, switch devices or use **Lights off** to stop the animation. Avoid running two effects apps on the same controller.

<img src="effects.png" width="42%" alt="Theme wave with brightness and speed controls">
<img src="hsv.png" width="42%" alt="Saturation and value pad with hue slider">

### Edit a gradient or fade

<img src="gradient.png" width="300" alt="Qt preview of a four-stop gradient using shell colours">

1. Choose **Gradient** for a static pattern or **Fade** for an animation. The default pair starts at the selected swatch and ends four swatches ahead.
2. Open **Edit colours** and select a stop. Pick a named shell colour or enter a six-digit hex value. Add, remove or reverse stops. The strip previews the colours at full intensity.
3. Press **Apply colours** to send the result at the current brightness. **Cancel** discards the draft. You can switch directly between Gradient and Fade to reuse the same stops.
4. Turn on **Follow shell theme** to update named colours when the theme changes. Fixed hex colours stay fixed. The switch is disabled for an entirely fixed set. To reuse the mix later, save a preset.

A two-LED device displays only the endpoints of a static gradient. Use Fade to see every stop over time, including on a single LED. Comet, Ripple and Sparkle use the selected swatch or custom colour in SDK order. Physical placement varies by device.

## Save and recall

| Choose | When you want to save | How to recall it |
| --- | --- | --- |
| **Preset** | One selection, including mode, brightness, speed, stops and theme sync | Select the original device or group, then choose the preset under the save icon. |
| **Scene** | Different modes or LED colours on several devices | Choose the saved name under **Save → Scenes**. This ends sync. |
| **Global profile** | A configuration managed by OpenRGB | Choose a profile in the editor. It applies immediately across devices and ends sync. |

You can store up to 12 presets and 12 scenes. Saving under an existing name replaces it. To delete one, select the bin and confirm with the check mark. The global profile menu appears only when the SDK reports saved profiles.

### Scenes and sharing

<img src="scenes.png" width="280" alt="Saved scene with apply, export and delete actions">

1. Set the lights on each device. Open the save icon and choose **Scenes**. Refresh to read the current SDK values. The count shows how many compatible controllers the plugin can capture. Select a primary mouse first if OpenRGB exposes the same hardware twice.
2. Enter a name and save. Each scene holds 1–16 controllers, with up to 512 reported LED colours per device. A scene captures modes and reported colours. It cannot capture a moving effect's timing or a complete OpenRGB profile.
3. Select the saved name to apply. This ends theme sync. All saved devices must be present, unambiguous and have matching modes and LED layouts. Hardware can fail partway through an operation. The popup reports partial success.
4. The copy icon displays JSON. Select that text and use Ctrl+C. To import, paste into the JSON field and choose **Import**. Import requires a new name and leaves the lights unchanged. Only share scenes with trusted people. JSON contains stable device fingerprints and works with matching hardware. There is no automatic clipboard access.

## Popup settings

Select one device and open the gear to give it a nickname or star it. Press **Save**. Favourites appear first after the all-devices option. Clear the name to use the SDK name again.

Open the gear beside Refresh, or use the gear on the connection screen while the SDK is offline. The six switches save immediately and are also available under **Settings → Plugins → OpenRGB**.

<img src="settings.png" width="310" alt="OpenRGB device nickname, favourite, automatic startup and lighting restore settings">

*Settings at 150% in the offscreen Qt host.*

Scroll down to **Bar and popup** to change the synced ring tint, live LED previews, the initial picker (RGB or HSV) and opening or closing motion. Disabling live preview leaves the hardware animation running. **Lighting rules** stays at the bottom of the page. Open it to adjust battery, idle, night and lock behaviour. Press **Done** to return to settings.

## Automatic startup

<img src="connection.png" width="300" alt="Qt preview of the connection screen with automatic startup switched off">

Open **Settings → Plugins → OpenRGB**. Lighting restore defaults to on. Automatic server startup requires your permission.

- **Start OpenRGB automatically** checks the SDK when the plugin loads, even with the popup closed. A working server is reused. If no server answers and no OpenRGB process is detected, the plugin starts a background server on `127.0.0.1:6742`. Turning the switch off, revoking Run programs or unloading the plugin stops its own server. Other clients using that managed server will disconnect.
- **Restore lighting at login and wake** remembers the last successful manual selection, including its device or group, region, mode, brightness, speed and gradient stops. Lights off stays off. A global profile is recalled by its unique name. **All compatible devices** applies to the compatible devices present at restore time. The plugin also keeps the last reported mode and colours for up to 16 individually edited controllers. It can restore independent LED colours when a device returns. Only one software effect or theme target runs at a time. Loading a global profile supersedes older manual records.
- **Follow shell theme** takes priority and uses the current shell colours and lighting rules. It has its own saved setting. Turn off both follow and restore to disable automatic lighting writes.

After updating, check the restore switch and apply your preferred lighting once. An existing synced theme is already saved. Close the popup and suspend or restart. The plugin waits for your desktop, the SDK and the selected hardware. A missing device or group member never falls back to all devices. The plugin cannot control firmware lighting before login or while the computer is powered down. On Linux it listens for login1 wake events with `gdbus`. If the monitor cannot run, a desktop timer can detect longer sleeps.

[Choose a server startup method](SETUP.md#connect-openrgb) if you use Flatpak or an existing OpenRGB instance. The plugin waits up to a minute for device detection. It retries unexpected managed exits with delays of 2, 4 and 8 seconds. Use **Try again** after correcting an installation problem. A separately managed server is checked on the next request, without continuous idle polling.

## Lighting rules

Choose a device, zone or group, turn on **Follow shell theme**, then open **Rules**. All four switches start off. The settings travel with the current sync target. The popup can stay closed.

<img src="rules.png" width="300" alt="Qt preview of the four optional lighting rules with sample shell controls">

| Rule | Initial setting when enabled |
| --- | --- |
| On battery | Cap brightness at 60% while Serpantinum reports battery discharge |
| Night mode | Warm colours and cap brightness at 35% from 22:00 to 07:00 local time |
| When idle | Cap brightness at 10% after five minutes of Wayland idle time |
| Lights off when locked | Send black while the login session reports a lock |

Adjust the limits, night hours and idle delay in the panel. The lowest applicable limit wins. The brightness slider keeps your original setting, and the label shows the active limit or lower requested level. Night mode reduces green and blue in the output, including fixed gradient stops. Turning off sync during an adjustment restores the requested output. Custom hex colours and global profiles end sync.

Lock detection checks `loginctl show-session auto --property=LockedHint --value` every ten seconds while enabled and synced. Your locker must update this hint. If the command fails, the plugin retains the last known lock state and retries after a minute. Idle detection requires Quickshell's Wayland IdleMonitor. Battery dimming requires System permission and battery information from Serpantinum.

## Keyboard shortcuts

Bind one of these commands in your compositor to toggle the full editor or compact controls. They use the running shell.

~~~sh
serpantinum plugin popup krishiv.openrgb lights toggle
serpantinum plugin popup krishiv.openrgb quick toggle
~~~

## Previews

[Marketplace preview](../preview.png) · [Dark editor](dark.png) · [Light editor](light.png) · [Bar icon sizes](rgb-ring.png) · [Mixer](mixer.png) · [Settings](settings.png) · [Scenes](scenes.png)

The dark and light editor images show the plugin QML at 150% scale in an offscreen Qt host with Serpantinum controls and sample devices. Some detail views use substitute shell controls. Actual layouts depend on device capabilities, font and desktop scale. See [what we tested](TESTING.md).
