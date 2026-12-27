# Implementation and release plan

1. Inspect the public API, contribution types and upstream examples. Check the actual QML signal names and the client library mode handling.
2. Implement read-only inventory, independent target resolution and bounded colour/profile requests. Exercise errors without hardware.
3. Add the shared controller, horizontal and vertical face, popup, translated copy and persistent opt-in sync. Verify debounce and manual overrides.
4. Run automated checks and render with Qt. Package source with setup and removal instructions.
5. On a Serpantinum workstation, complete the manual checks in TESTING.md. Capture a live preview and validate again before any public submission. Review the local helper and permission disclosure with the maintainer.
