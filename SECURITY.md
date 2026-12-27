# Security

The plugin runs Python helpers with your desktop account permissions. Review the checkout before linking it. Serpantinum reloads linked code when it changes. Disable the plugin before checking out an untrusted branch.

The bridge and animation worker contact the local OpenRGB server on 127.0.0.1 port 6742. Keep that service restricted to trusted clients. Revoke Run programs in Serpantinum to prevent further requests. An active bridge request may still finish. Animation uses a permission-gated Quickshell.Io Process to keep a single local SDK connection open. It receives JSON on stdin and exits on EOF. Revoking exec clears the effect payload and stops the child. No system service is installed.

For vulnerabilities, use GitHub private vulnerability reporting if available. Otherwise open a minimal issue requesting a private contact channel. Omit exploit details, secrets, logs and hardware identifiers from public issues.
