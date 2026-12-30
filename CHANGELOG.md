# Changelog

[GitHub releases](https://github.com/krishiv2489/serpantinum-openrgb/releases) · [Update an existing installation](docs/SETUP.md#update) · [Verification](docs/TESTING.md)

## 1.0.1

- Use Serpantinum settings rows, quieter section headings and a distinct shuffle button background.
- Translate the idle duration and show required and optional commands in Settings → Plugins.
- Space out offline background scans to at most once every 30 seconds after repeated failures. Opening the editor scans immediately.
- Show dark and light editors side by side in the landscape marketplace preview.

## 1.0.0

- Add named multi-device scenes with JSON export, validated import and exact LED layouts.
- Remember individual controllers, detect SDK inventory changes, and restore supported devices on reconnect.
- Star and rename devices. Right-click for compact lighting controls. Preview up to 512 LEDs.
- Gate the optional battery rule on Serpantinum System permission. Existing users can leave it off.
- Validate and link against Serpantinum core in CI. Verify the pinned Python wheel during setup.

## 0.8.0

- Open settings from the bar popup or connection screen. Group startup and appearance preferences and link to lighting rules.
- Choose HSV on open, reduce popup motion or disable animated previews without stopping the effect.
- Align brightness and speed controls and label the schedule, idle delay and brightness limits.

## 0.7.0

- Restore the last successful selection, Lights off or a global profile at login and after wake by default. Resume theme sync with current colours and limits. Keep server startup opt-in.
- Add optional battery, night, idle and lock rules for the current theme sync target.
- Display the effective brightness while preserving the requested intensity and preset values.
- Shorten software mode labels in the bar popup so Spectrum fits beside the zone and map controls.

## 0.6.0

- Add Comet, Ripple, Sparkle and Colour fade to compatible Direct targets and groups.
- Edit two to five gradient stops with fixed hex values or named shell colours. Preview, reverse, apply and save a mix.
- Keep old two-colour gradients and single-LED Wave requests compatible.
- Stop the animation timer while output is constant. Preserve gradients with a black first stop during restore.

## 0.5.0

- Add adaptive device maps, validated keyboard matrices, paged LED selection and direct colour editing.
- Save named groups and synchronize theme roles, static gradients and Direct-mode effects.
- Validate membership before writing and stop group playback when an inventory scan loses a member.

## 0.4.0

- Offer opt-in startup of a local OpenRGB server with bounded crash recovery.
- Guide first-time users through permissions, missing packages, hardware detection and existing GUI sessions.
- Optionally restore one device selection after checking its identity and capabilities.

## 0.3.0

- Add a theme gradient and Direct-mode breathing, wave and spectrum with adjustable speed.
- Preview three mouse LEDs and tap each to select its region. Hide redundant whole-device zones.
- Add RGB and HSV editing, random colour and 12 local presets.
- Show the active mode and allow one mouse controller to be chosen for group writes.
- Use one reconnecting SDK connection per animation. Skip duplicate frames and stop previews while closed.

## 0.2.0

- Add native modes, zone and small-device LED selection, and a theme palette across addressable LEDs.
- Add a final swatch for RGB mixing and last custom colour recall.
- Increase the popup to 360 × 420 with consistent outside margins and stable action rows.
- Verify targeted SDK packets in a loopback test.

## 0.1.0

### Live controls

- Animate the 340 × 368 popup and show a live brightness preview.
- Apply swatches and complete hex colours directly. Combine rapid edits into one pending update.
- Default to all compatible devices on first use. Tap the mouse preview to cycle individual targets.
- Keep sync controls interactive and select global profiles in one step.

### Development build

- Select one device by identity or explicitly target all compatible devices.
- Apply nine shell colours, custom hex colours and scaled intensity.
- Follow a shell colour across theme changes with opt-in persistence.
- Load existing global profiles and report partial device support.
