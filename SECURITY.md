# Security and privacy

## Report a vulnerability

Use **Security → Report a vulnerability** on [GitHub](https://github.com/krishiv2489/serpantinum-openrgb/security) if the option is available. Otherwise open a [minimal issue](https://github.com/krishiv2489/serpantinum-openrgb/issues/new) asking for a private contact channel. Keep exploit details, credentials, logs, exported scenes and hardware identifiers out of public reports.

In private, include the affected version or commit, the impact and the smallest example that reproduces the problem.

## Permissions

Serpantinum plugins run with your desktop account's privileges. Review the source before installing or linking. A linked checkout reloads as files change. Disable it before switching to code you do not trust.

| Permission | Purpose | When disabled |
| --- | --- | --- |
| **Run programs** (`exec`) | Run the local Python helpers, monitor wake events and optionally start OpenRGB or check the session lock | Stops the plugin's managed processes and prevents new SDK requests. An in-flight command can finish. |
| **System** (`system`) | Read battery state for the optional dimming rule | Battery dimming is unavailable. Other lighting controls remain usable. |

## Processes and connections

- [bridge.py](bridge.py) and [effects.py](effects.py) connect to the local OpenRGB SDK at `127.0.0.1:6742`. OpenRGB handles USB devices. Keep the server restricted to trusted clients.
- The animation worker reads JSON through standard input and exits on end of input. A separate idle SDK connection listens for device changes when recovery or theme sync needs it.
- [Automatic startup](docs/GUIDE.md#automatic-startup) is opt-in. [server.py](server.py) checks the local port, Linux process names and native OpenRGB command options. It requires support for a loopback bind. Use a trusted `openrgb` executable on your desktop's `PATH`. The plugin installs no service and leaves existing servers alone. Disabling management disconnects other clients using the plugin's own server.
- With saved lighting or sync active, a fixed `gdbus` command monitors login1 wake events. The optional lock rule queries `LockedHint` with `loginctl`. The idle rule uses Quickshell's Wayland idle monitor. Session state stays in memory.

## Stored data and setup

Settings can include device nicknames, a profile name, preferences and lighting records. [Scene exports](docs/GUIDE.md#scenes-and-sharing) contain stable device fingerprints, mode and layout identifiers and colours. Treat them as private. Import validates the data. Applying a scene checks the connected hardware before writing.

The plugin needs no internet connection at runtime. Running [setup.sh](setup.sh) manually uses pip to install a hash-pinned SDK wheel. The `--dependencies-only` option preserves a shell-managed installation. See [removal](docs/SETUP.md#removal) for what stays on disk.
