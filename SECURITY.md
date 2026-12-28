# Security

The plugin runs Python helpers with your desktop account permissions. Review the checkout before linking it. Serpantinum reloads linked code when it changes. Disable the plugin before checking out an untrusted branch.

The bridge and animation worker contact the local OpenRGB server on 127.0.0.1 port 6742. Keep that service restricted to trusted clients. Revoke Run programs in Serpantinum to prevent further requests. An active bridge request may still finish. Animation uses a permission-gated Quickshell.Io Process to keep a single local SDK connection open. It receives JSON on stdin and exits on EOF. Revoking exec clears the effect payload and stops the child. No system service is installed.

For vulnerabilities, use GitHub private vulnerability reporting if available. Otherwise open a minimal issue requesting a private contact channel. Omit exploit details, secrets, logs and hardware identifiers from public issues.

Automatic startup is optional and requires Run programs. The launcher checks Linux process names and the local port, reads the native OpenRGB CLI help and runs the executable located on the desktop PATH as your user. Use a trusted installation. It requests loopback binding explicitly and refuses builds missing the required flags. The plugin does not reconfigure existing servers, elevate privileges, install services or edit startup files. Disabling management stops only the process launched through Quickshell. Other clients connected to that server will lose their connection.

Optional lighting rules read battery state through UPower and idle state through Quickshell's Wayland IdleMonitor. While lock detection and theme sync are both active, the exec permission also runs a fixed loginctl query for the current session's LockedHint. Only the rule preferences are saved. Session state stays in memory.
