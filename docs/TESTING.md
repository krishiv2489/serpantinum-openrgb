# Verification

[Contributor setup](../CONTRIBUTING.md#test-a-change) · [Live acceptance](#live-acceptance-still-required) · [Startup](#startup-checks) · [Maps](#maps-and-groups) · [Rules](#lighting-rules) · [Release checks](#100-release-checks)

## Development checks

After running the plugin setup script, use the following commands from the source folder. For an isolated environment without Serpantinum, follow the [contributor setup](../CONTRIBUTING.md#test-a-change) instead.

~~~sh
PYTHONPATH="$HOME/.local/share/krishiv.openrgb/python" python3 -B -m unittest discover -s tests -v
bash -n setup.sh
serpantinum plugin validate .
~~~

The Python suite covers inventory, identity and reorder, duplicate and missing devices, malformed colours, partial support, mode changes, profiles and manifest references. Its loopback fixture uses a random port and the actual openrgb-python 0.3.8 client. It checks the whole-device, zone and single-LED payloads and profile request. It does not use real devices. The helper requests protocol 3 to avoid unnecessary server plugin discovery. Newer server versions need to support this protocol.

The 1.0.0 release checks included 67 Python tests, Qt 6.12.1 QML syntax parsing and offscreen dark and light layout checks. Run `python tests/live_popup.py` with PySide6-Essentials installed to check the real popup and controller against SDK stand-ins. This covers target changes, burst coalescing, permission changes, delayed responses and exit completion. It used a substitute shell context, dropdown, input, glass layer and bar host with sample inventory. Qt reported an inherited enabled property warning in upstream Draggable. The full shell and hardware were unavailable.

For 1.0.1 the popup test checks all six settings rows, the shuffle button background, translation of the idle delay and the retry schedule. It advances the retry timer explicitly and also waits for a real timeout during the wake test. The editor and settings screenshots use Serpantinum controls at 150% scale with a substitute theme, glass layer, popup host and sample SDK responses.

## Live acceptance still required

1. Validate, link and inspect Settings → Plugins for problems. Revoke exec and verify that no new process runs. Restore permission and refresh.
2. Check horizontal and vertical bars, multiple monitors, preview, 100% and 150% scaling, light and dark palettes. Check keyboard focus, dropdown clipping, long names, text entry and slider release.
3. Confirm opening the popup leaves lighting unchanged. The initial target is all compatible devices. Select the mouse. Tap red and blue, set brightness to 50% and tap Lights off. Verify a second device stays unchanged.
4. Enable Follow shell theme on one role, close the popup, change shell themes and restart the shell. Confirm one settled colour is applied per change. Stop and change the theme again. Verify no lighting write.
5. Disconnect the selected device, reorder devices and refresh. Verify no fallback to all. Test a device with no direct colour control.
6. Stop and restart the server, then refresh. Check no-device and partial-result messages. Verify a saved profile affects its intended devices and disables sync.
7. Check the preview against the installed shell in both themes. Verify the bar and both popup actions.
8. On a single device, verify that the offered hardware effects agree with OpenRGB. Try a mode with its own colours and confirm theme sync is disabled. Return to Solid colour.
9. In Direct mode set different colours on two regions and confirm the second write leaves the first intact. Test palette updates across a theme change and verify the selection after restarting.
10. Check the final swatch, channel endpoints, last colour recall, 150% scale and bottom padding with profiles present and absent.
11. On a three-LED mouse select left, centre and right in turn. Set red, green and blue. Verify SDK ordering against the actual device. Tap the selected dot again and apply a gradient. Check the midpoint.
12. Start Wave, close the panel, adjust the shell theme with follow enabled and reopen. Change speed and brightness. Disconnect and restart the server. Verify the same controller resumes. Revoke exec and verify the worker stops.
13. Test Spectrum and Breathing on one LED. Switch to a solid colour and check there is no subsequent animation write. Try the group mouse filter, then disconnect its preferred controller and verify no fallback.
14. Save a preset, reload the shell, restore it on its original target and verify deletion requires confirmation. Try another target and a missing zone.

The Qt harness uses substitute shell controls and a process double. The separate Python session tests exercise a real SDK client against a loopback protocol fixture. Neither verifies the live shell process API or physical LEDs.

## Startup checks

The automated suite tests a real process replacement using a stand-in CLI, exclusive launch, a live loopback listener, missing flags and a simulated competing bind. The Qt harness covers login with the panel closed and permission changes.

1. Use a fresh configuration. Without permission or consent, verify no automatic OpenRGB launch. Enable Run programs and opt in from the connection screen.
2. Restart the shell with the popup closed. Verify a single foreground OpenRGB process and loopback binding with `ss -ltnp 'sport = :6742'`. Disable automatic launch and verify that process exits.
3. Start an external SDK server and record its PID. Enable and disable the plugin. Confirm the same external server remains. Repeat with the GUI open and SDK disabled. Expect instructions and no second instance.
4. Stop a managed test instance unexpectedly. Check recovery, repeated failure cutoff and Try again. Revoke permission while starting and during animation.
5. With restore enabled, paint one LED. Restart with the popup closed and the device unplugged. Connect it and verify only the saved LED is addressed. Repeat with Lights off, a named profile and a group with a missing member. Verify no fallback or profile replay loop.
6. Suspend and resume with theme Spectrum running and the popup closed. Verify speed, brightness and active limits. Repeat with delayed SDK startup and an unchanged solid colour. Make a different choice during the wake delay and check it wins. Disable follow and restore, then verify wake sends no lighting commands.
7. With automatic startup off and a saved colour, close the editor and stop the SDK. Check that retry gaps grow to 30 seconds. Reopen the editor and verify an immediate scan. Restart the SDK and confirm recovery on the original device.

## Maps and groups

1. Check a keyboard with gaps and a second zone. Verify each key against the SDK label and confirm a key beyond index 32 leaves adjacent keys unchanged. Try a long strip on page two.
2. Compare diagrams with SDK order. Check fallback hardware with native modes only, a multi-zone controller, a three-light mouse and a controller with more than 512 LEDs.
3. Group two controllers and leave a third unselected. Check colour, brightness, theme changes and Lights off. Try a gradient and Wave on compatible members. Check the third device stays unchanged.
4. Unplug a member, reorder controllers and refresh. Confirm there is no fallback write. Restore the exact membership and retry. Change the group and check that an older preset cannot address the changed set.
5. Verify keyboard navigation, long device names, light and dark themes and fractional scaling on the live shell. The automated Qt tests use substitutes for the shell controls.

## Gradient and animation checks

1. Apply three colours on a three-LED target, then reverse them. Confirm the centre remains unchanged. Check two endpoints on a two-LED device.
2. Mix fixed and shell colours, toggle follow and change themes. Verify only the named stops change. Test a black first stop with lighting restore enabled.
3. Cancel a draft and verify the previous lighting stays active. Enter malformed hex and verify Apply stays disabled. Save a five-stop preset and reload it.
4. Switch between Gradient and Colour fade, then try Comet, Ripple and Sparkle. Verify speed, brightness, group timing and direct selection of a custom colour. Check the physical order on each controller.

## Lighting rules

1. Choose a single synced device. Enable battery dimming and unplug AC. Check that the cap applies to solid colours, a gradient and an animation. Verify a lower user brightness stays lower.
2. Set the night interval across midnight, then across the current hour. Verify the warmth and cap. Equal hours disable the interval.
3. Set idle delay to one minute. Let the compositor idle, then resume input. Verify the previous effect and intensity return.
4. Check that the locker updates LockedHint. Lock and unlock with the popup closed during a group effect. Allow one polling interval for each transition. Turn off sync while dimmed and verify the requested intensity returns.

## Popup preferences

1. Open the gear with the SDK online and offline. Check all six switches against Settings → Plugins → OpenRGB. Reopen the popup to verify persistence.
2. Scroll and tab through preferences at 100% and 150% scale. Open Lighting rules and return. Check both night labels, idle delay and caps.
3. With Spectrum playing, disable live preview. Check the mouse keeps animating and the popup stops refreshing its LED colours. Enable preview and verify the speed stays unchanged.
4. Enable HSV and reduced motion. Check the colour field opens first, RGB remains available and closing the popup completes without a delay.

## 1.0.0 release checks

The package job builds the pinned Serpantinum core and validates and links the repository in an isolated XDG directory. The main dark and light previews use the actual plugin QML and upstream SDK controls with an offscreen Qt host, sample device inventory, theme values and glass disabled. Live compositing, the shell permission prompt, USB hardware and physical suspend remain separate manual checks.

- Star the second device, rename it and confirm the selected identity stays unchanged. Try both bar buttons.
- Set distinct red, green and blue LEDs. Save a scene. Change each LED independently and apply the saved scene. Check the order after disconnect and login.
- Export JSON, remove the scene, import and verify no writes until Apply. Test an invalid payload, an unplugged member and a changed layout.
- Revoke System permission while the battery cap is active. Confirm it stops applying and ordinary lighting still works.
- Verify installation with `bash setup.sh --dependencies-only` leaves the marketplace installation type unchanged.

## Cleanup

Only on a disposable test installation, follow the [removal steps](SETUP.md#removal) for its source. Confirm that the bar module disappears, a linked source folder is preserved and any externally managed OpenRGB process keeps running. Removing or unlinking a plugin forgets its settings.

Use the [release checklist](IMPLEMENTATION-PLAN.md#prepare-an-update) to record the results before publishing.
