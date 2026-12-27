# Technical design

## Source review

[Getting started](https://serpantinum.dev/plugins/getting-started) and [SDK](https://serpantinum.dev/plugins/sdk) define API 1. [Guidelines](https://serpantinum.dev/plugins/guidelines) favour reactive work, SDK controls, scaled dimensions and translated strings. Reviewed the upstream SDK QML, [Phone Connect](https://github.com/ilyamiro/serpantinum-phone-connect/tree/7a4c4323d33a8be501af616dd46607096721440c) for shared state and popup boundaries, [Bongo Cat](https://github.com/ilyamiro/serpantinum-bongo-cat/tree/8647372892d2bec0d495394db655a9662b6cd960) for bar contributions and [Dice](https://github.com/ilyamiro/serpantinum-dice) for metadata. Dice contributes a quick action. This workflow belongs on the bar.

## Boundaries

BarFace opens the anchored Popup. A single PluginMain owns inventory, saved sync configuration and the busy flag. Manual colour edits share one 150 ms timer and a single pending command. The command carries its original target. Changing devices invalidates queued writes. Profile changes supersede pending colours. Shell UI colours come from plugin.theme. RGB intensity multiplies each channel before transmission, independent of hardware brightness registers.

plugin.exec starts one bounded Python process per operation with separate arguments. Only exec is required. The helper uses the [OpenRGB SDK client](https://openrgb-python.readthedocs.io/en/stable/pages/api.html) on loopback port 6742. No CLI text scraping, subprocess shell or direct USB. Isolate the dependency outside the linked directory. A fresh inventory precedes every request. Hash controller metadata to avoid retaining raw serials in settings. Duplicate identities block individual writes. Location changes can require reselection. Identical devices without serials cannot be distinguished if swapped at the same location.

Use Direct or Static where supported, then a colour-capable active mode. Skip incompatible devices. Aggregate partial results, never silently retry failed devices in a tight loop. A timeout or failure can leave some lights changed. Profile operations affect the whole server. No rollback. OpenRGB may persist changes according to its device drivers.

Theme changes restart a short debounce. One pending change can follow a busy request. Startup sync is opt-in via the saved configuration. No idle polling. Refresh explicitly after hotplug or a failed connection. Stopping suppresses future work, an in-flight command can finish.

## Device capabilities in 0.2

The existing scan adds controller modes, nonempty zones and small-device LED targets. The three-argument paint path remains the default. Scoped paints append a mode token, region token and optional packed RGB palette. Rebuild tokens on each request, reject stale or ambiguous targets and never substitute a whole-device write for a missing zone. Native modes are device-wide. Independent writes use OpenRGB zone and single-LED operations in a per-LED mode. The theme palette is a static pattern updated on theme events, without an animation daemon.

The design follows the [OpenRGB SDK](https://openrgb.org/sdk.html). The [Effects Plugin](https://openrgb.org/plugins.html) informed the Direct-mode capability check. [OpenRGB Accent Color Sync](https://extensions.gnome.org/extension/8331/openrgb-accent-color-sync/) inspired the desktop accent workflow. The plugin does not bundle these projects or run the Effects Plugin.
