OpenRGB for Serpantinum 1.0.1 improves popup settings and reduces background work when the SDK is offline.

## Changes

- The six preference switches use Serpantinum settings rows. The shuffle button is visible before hover, and the idle delay can be translated.
- Settings → Plugins lists Python and the optional programs used for server startup, wake events and the lock rule.
- When sync or restore is waiting for OpenRGB, background scans retry after 4, 8, 16 and then 30 seconds. Opening the editor triggers an immediate scan.
- The [marketplace preview](../preview.png) shows both light and dark themes without cutting off the controls.

## Installation and updates

Follow the [installation guide](../README.md#install-on-cachyos-or-arch) or [update your existing copy](SETUP.md#update). Use a current Serpantinum shell with support for the manifest's `programs` field. This patch keeps existing settings and permissions. Automatic server startup remains opt-in.

## Verification

The [test plan](TESTING.md) covers SDK behaviour, popup interactions and manifest validation. Live USB, sleep and compositor checks require a running desktop with compatible hardware.
