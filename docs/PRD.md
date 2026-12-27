# OpenRGB for Serpantinum • Product requirements

A single bar icon opens lighting controls without leaving the active workspace. Primary scenario: select a mouse, match it to the shell, and keep a keyboard on its existing effect.

| User goal | Acceptance condition |
| --- | --- |
| Keep the bar quiet | One palette glyph on either axis, optional status conveyed by colour and tooltip. Preview cannot send commands. |
| Choose scope | Show the local device inventory. Require explicit selection of a device or all compatible devices. Never broaden a missing selection. |
| Set a colour | Pick a shell swatch or enter six hex digits, preview intensity, then Apply once. Black functions as lights out where supported. |
| Follow a theme | Choose a palette role and start sync. Persist role, target and intensity together. Changes work with the popup closed. Stop without another write. |
| Use themed effects | Load an existing global OpenRGB profile explicitly. Show its scope. Pause sync before manual writes. |
| Recover | Explain missing permission, runtime, server, device and unsupported modes. Refresh without restarting the shell. |
| Respect privacy | Local SDK only. No telemetry, privileged hardware access or automatic service setup. |

Out of scope for 0.1: writing firmware or profiles, per-LED animation, remote servers and claiming physical confirmation. The OpenRGB application remains the editor for complex zone layouts and effects.
