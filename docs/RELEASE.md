OpenRGB for Serpantinum 1.0.0 brings device, zone and LED controls to the bar. Left-click for the editor or right-click for quick controls. Use the gear to star or rename a device. Choose the save icon and Scenes to capture a layout or transfer it as JSON.

## Installation

Install Python 3.11+, pip, native OpenRGB and a running Serpantinum shell. Review the code and follow the [installation guide](https://github.com/krishiv2489/serpantinum-openrgb/blob/v1.0.0/README.md#install-on-cachyos-or-arch). A GitHub install can appear as unchecked until the marketplace approves it.

Allow Run programs for the local SDK. The new System permission is only needed for the optional battery rule. Automatic server startup remains off until you enable it. Existing linked users can update their checkout without unlinking.

## Recovery and limits

Restoration is on by default. Keep one active theme or software effect and recover independent device colours when the SDK reports a reconnect. Scenes use reported colours and modes, up to 16 devices and 512 LED colours per device. Lighting before login and firmware persistence depend on the hardware.

## Verification

The release checks include 67 Python tests, Qt popup interaction tests, and validation and linking with Serpantinum core in an isolated directory. USB behaviour, real sleep and wake, and compositor-specific behaviour require live testing. See [the checklist](https://github.com/krishiv2489/serpantinum-openrgb/blob/v1.0.0/docs/TESTING.md).
