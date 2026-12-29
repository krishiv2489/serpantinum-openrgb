# Implementation and release plan

1. Inspect the public API, contribution types and upstream examples. Check the actual QML signal names and the client library mode handling.
2. Implement read-only inventory, independent target resolution and bounded colour/profile requests. Exercise errors without hardware.
3. Add the shared controller, horizontal and vertical face, popup, translated copy and persistent opt-in sync. Verify debounce and manual overrides.
4. Run automated checks and render with Qt. Package source with setup and removal instructions.
5. Add a capability-filtered effect menu, three-LED selector, HSV pad and device presets. Keep static writes separate from animated Direct output.
6. Exercise reconnection, duplicate suppression, permission loss and stale targets. Inspect 100% and 150% layouts.
7. Keep server startup opt-in. Restore lighting by default at login and wake. Verify preflight, process ownership and recovery with the panel closed.
8. On a Serpantinum workstation, complete the manual checks in TESTING.md. Capture a live preview and validate again before any public submission. Review the local helper and permission disclosure with the maintainer.

## Adaptive device milestone

1. Extend the read-only scan with device kind, LED tokens, colours and validated matrices.
2. Route the maps through existing scope validation and test selection on every diagram.
3. Add named membership, validate static writes and share one animation clock.
4. Test missing members, stale keys, mixed capabilities and clean shutdown. Verify physical ordering before release.

## Lighting effects milestone

1. Retain the one-shot static bridge and shared animation worker. Add multi-stop gradients and four Direct effects.
2. Integrate a cancellable editor, colour previews, preset persistence and opt-in role tracking.
3. Verify endpoints, loop continuity, group routing, constant-output sleep, old presets and single-LED compatibility.

## First public release

1. Capture validated device modes and colours. Keep the previous primary selection for migration.
2. Add scenes, favourites, reconnect handling and the compact popup. Verify hotplug ordering, identity changes and import boundaries.
3. Validate and link using Serpantinum core in CI. Publish the checked main commit and submit it to the registry for independent review.
