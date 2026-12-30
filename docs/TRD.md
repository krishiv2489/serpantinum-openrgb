# Technical design

## Source review

[Getting started](https://serpantinum.dev/plugins/getting-started) and [SDK](https://serpantinum.dev/plugins/sdk) define API 1. [Guidelines](https://serpantinum.dev/plugins/guidelines) favour reactive work, SDK controls, scaled dimensions and translated strings. Reviewed the upstream SDK QML, [Phone Connect](https://github.com/ilyamiro/serpantinum-phone-connect/tree/7a4c4323d33a8be501af616dd46607096721440c) for shared state and popup boundaries, [Bongo Cat](https://github.com/ilyamiro/serpantinum-bongo-cat/tree/8647372892d2bec0d495394db655a9662b6cd960) for bar contributions and [Dice](https://github.com/ilyamiro/serpantinum-dice) for metadata. Dice contributes a quick action. This workflow belongs on the bar.

## Boundaries

BarFace opens the anchored Popup. A single PluginMain owns inventory, saved sync configuration and the busy flag. Manual colour edits share one 150 ms timer and a single pending command. The command carries its original target. Changing devices invalidates queued writes. Profile changes supersede pending colours. Shell UI colours come from plugin.theme. RGB intensity multiplies each channel before transmission, independent of hardware brightness registers.

plugin.exec starts one bounded Python process per inventory, static paint or profile operation with separate arguments. These commands need exec. The optional battery rule uses system. The helper uses the [OpenRGB SDK client](https://openrgb-python.readthedocs.io/en/stable/pages/api.html) on loopback port 6742. Lighting uses the SDK. No shell command strings or direct USB access. Isolate the dependency outside the linked directory. A fresh inventory precedes every request. Hash controller metadata to avoid retaining raw serials in settings. Duplicate identities block individual writes. Location changes can require reselection. Identical devices without serials cannot be distinguished if swapped at the same location.

Use Direct or Static where supported, then a colour-capable active mode. Skip incompatible devices. Aggregate partial results, never silently retry failed devices in a tight loop. A timeout or failure can leave some lights changed. Profile operations affect the whole server. No rollback. OpenRGB may persist changes according to its device drivers.

Theme changes restart a short debounce. One pending change can follow a busy request. Startup sync is opt-in via the saved configuration. After an offline, empty, missing or failed response, the open editor retries inventory every four seconds. With the editor closed, pending sync or restore retries after 4, 8, 16 and then 30 seconds per attempt. Opening the editor, a wake scan or a manual refresh bypasses the delay. Recovery or cancellation resets it. Healthy idle devices are never polled. An in-flight command may finish after cancellation.

## Device capabilities

The existing scan adds controller modes, nonempty zones and bounded individual LED targets. The three-argument paint path remains the default. Scoped paints append a mode token, region token and optional packed RGB palette. Rebuild tokens on each request, reject stale or ambiguous targets and never substitute a whole-device write for a missing zone. Native modes are device-wide. Independent writes use OpenRGB zone and single-LED operations in a per-LED mode. The theme palette is a static pattern updated on theme events, without an animation daemon.

The design follows the [OpenRGB SDK](https://openrgb.org/sdk.html). The [Effects Plugin](https://openrgb.org/plugins.html) informed the Direct-mode capability check. [OpenRGB Accent Color Sync](https://extensions.gnome.org/extension/8331/openrgb-accent-color-sync/) inspired the desktop accent workflow. The plugin does not bundle these projects or run the Effects Plugin.

## Animation and review notes

The [Quickshell Process](https://quickshell.org/docs/v0.2.1/types/Quickshell.Io/Process/) import in EffectStream.qml allows bidirectional communication with one child. The shell's one-shot exec callback cannot supply ongoing stdin. Main.qml checks exec before providing a payload. The command is a fixed argument vector. Animation configuration travels as newline-delimited JSON. Losing permission clears it and stops the worker.

The worker resolves the device by identity and the zone by token before selecting Direct. It uses fast SDK writes, a monotonic frame clock capped at 20 Hz and a preview limited to 10 Hz while the popup is visible. Black output sleeps until input or an SDK event. An unexpected readable socket invalidates cached indices. Failures retry with exponential backoff up to 30 seconds. Recheck this socket behaviour before upgrading the pinned Python SDK. The driver may reset other LEDs when switching hardware modes.

All-compatible writes skip duplicate IDs or matching device types with identical /dev/ locations. Different names or locations alone cannot prove two controllers represent one mouse. A user can restrict group writes to one mouse ID. Missing preferred mice block the group write. Global profiles always use server scope.

## Managed server in 0.4

Main.qml requests inventory on opt-in startup. Only a refused SDK connection allows ManagedServer.qml to run the local launcher through a non-detached Quickshell.Io Process. A successful inventory, even with no devices, cancels startup probes. Timeouts and malformed responses cannot trigger another server. A 1.5 second readiness timer stops after 60 seconds. Exit retries rescan first, back off for 2, 4 and 8 seconds, then stop until a manual retry. A minute of healthy operation replenishes the retry budget.

server.py holds a nonblocking read-only file lock on the installed launcher across exec. It checks the local port and Linux process names before and after testing the native binary's help output for loopback support. It then replaces itself with foreground OpenRGB using a fixed argument vector. Quickshell therefore owns the same PID throughout. No PID from /proc is ever signalled. A competing external launch between the last check and bind is still possible. Separate plugin installations do not share the file lock.

Lighting restore keeps a primary selection or profile plus independently captured device records. Follow settings take priority. With exec permission and a saved intent, a gdbus monitor watches login1 PrepareForSleep(false). If the process is unavailable a four-second timer looks for gaps over six seconds. A 1.2 second delay coalesces wake events before clearing the stream and sync cache and requesting inventory. Manual changes cancel the delay. The existing retry path waits for missing hardware or an offline server. Reuse preset validation for saved scopes and require unique profile names. All compatible devices retains its live membership semantics.

## Device maps and group routing in 0.5

The bridge maps SDK device categories to presentation hints. A fan name on a case, accessory or unknown controller only affects the diagram. The map accepts complete rectangular keyboard matrices up to 40 columns by 16 rows and converts zone-local offsets to controller LED indices. Holes stay empty. Other LEDs use bounded pages in SDK order. The map uses reported colours and sends writes through the existing zone path. Controllers beyond 512 LEDs fall back to their zones and whole-device controls.

A named target encodes the sorted controller identity hashes. Names remain in shell settings. The parser accepts 2–16 distinct hashes and checks each against fresh inventory. Identical hardware paths within a type block a named group. Scoped zone and vendor-mode arguments are invalid for groups. Gradient and palette support are checked across all members before the first write. Static colour operations retain partial-result reporting.

One effect worker resolves all members and checks Direct capabilities before changing modes. It computes a shared phase and writes each device in sequence, suppressing unchanged frames independently. Network or hardware failures cannot roll back earlier writes. The topology notification path drops the entire cached set and resolves from scratch.

## Colour stops and animation in 0.6

GradientEditor.qml edits an independent list. Applying validates each role or hex value before replacing controller state. Presets and saved follow settings store the original tokens. The controller resolves named colours and scales RGB channels when constructing a command. Empty stop lists retain the earlier two-role default.

Static gradients interpolate in RGB between evenly spaced stops, including both endpoints. Colour fade uses the same ordered colours with cosine easing on the forward and return paths. Comet uses a short leading edge and an exponential tail. Ripple uses distance from the centre in LED order. Sparkle uses deterministic offsets so identical group layouts align. Uniform fades, waves and spectra sleep after one frame. The worker wakes on input or a topology change.

## Layout recovery in 1.0.0

LightingStore.qml bounds the saved device history to 16 entries and stores up to 12 named scenes. Records carry device and layout hashes, a mode token and packed RGB hex. They contain no executable arguments. The bridge reads fresh SDK inventory and validates all entries before applying a scene. A hardware exception after the first write yields partial success. The selected effect, profile or sync target takes precedence over background recovery.

The separate watch invocation blocks on a local SDK socket. A device-list update triggers a coalesced rescan and filters out controllers that were already present. EOF triggers full recovery after the server returns. The controller cancels delayed replay on new user intent. The bar and compact popup share the same controller. Only the full popup requests animation previews.
