# OpenRGB for Serpantinum • Product requirements

A single bar icon opens lighting controls without leaving the active workspace. Primary scenario: select a mouse, match it to the shell, and keep a keyboard on its existing effect.

| User goal | Acceptance condition |
| --- | --- |
| Keep the bar quiet | One compact icon on either axis, optional status conveyed by colour and tooltip. Preview cannot send commands. |
| Choose scope | Show the local device inventory. Default to all compatible devices on first use and show the active scope. Never broaden a missing selection. |
| Set a colour | Tap a swatch, enter a six-digit colour or release the slider for a live update. Black functions as lights out where supported. |
| Follow a theme | Choose a palette role and start sync. Persist role, target and intensity together. Changes work with the popup closed. Stop without another write. |
| Use themed effects | Load an existing global OpenRGB profile explicitly. Show its scope. Stop sync for profiles, custom colours and lights off. |
| Choose a mode or region | Discover native capabilities, restrict zone edits to addressable modes and reject stale selections. |
| Reuse custom colours | Offer all 24-bit colours and recall the last stored mix. |
| Recover | Explain missing permission, runtime, server, device and unsupported modes. Refresh without restarting the shell. |
| Respect privacy | Local SDK only. No telemetry, privileged hardware access or automatic service setup. |

For 0.3, provide a mouse preview for three addressable LEDs, RGB and HSV input, random colour, named presets, a static gradient and speed-controlled breathing, wave and spectrum. Send animation frames only to explicitly selected Direct-mode controllers. Stop the worker on permission loss. Avoid repeat writes of identical frames.

Writing firmware or profiles, remote servers and physical confirmation are outside the scope of this version. The OpenRGB application remains the editor for complex zone layouts and effects.

## First run and startup

Keep automatic launch and lighting restore independent and disabled until chosen. Reuse existing SDK servers, explain missing prerequisites in the popup and support login with the panel closed. Leave user-managed processes and startup settings intact. A previous group or global profile must never replay through single-device restore.

## Adaptive devices and groups

Offer a device-specific schematic, an SDK keyboard matrix where available and a generic fallback. Selecting a light must retain its exact scope in the main editor. Allow explicit device groups to share a colour or effect without changing unrelated devices. Never substitute all devices for a missing group or an absent member.

## Editable lighting

Users can preview and cancel a mix of two to five shell roles or fixed RGB colours. Apply reuses the selected target, zone and intensity. Only named colours track the shell. A saved mix retains its stops. New spatial effects require multiple LEDs and Direct mode. Colour fade also works on one LED.
