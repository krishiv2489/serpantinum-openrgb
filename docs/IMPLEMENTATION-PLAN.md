# Implementation history and release checklist

[Product requirements](PRD.md) · [Technical design](TRD.md) · [Verification](TESTING.md) · [Changelog](../CHANGELOG.md)

## Delivered milestones

| Version | Work | Review |
| --- | --- | --- |
| 0.1 | RGB ring, device selection, live colour updates and opt-in theme sync | [#3](https://github.com/krishiv2489/serpantinum-openrgb/pull/3), [#4](https://github.com/krishiv2489/serpantinum-openrgb/pull/4) |
| 0.2 | Native modes, zones, per-LED targets and the colour mixer | [#5](https://github.com/krishiv2489/serpantinum-openrgb/pull/5) |
| 0.3 | Presets, mouse LED preview, HSV and timed effects | [#6](https://github.com/krishiv2489/serpantinum-openrgb/pull/6) |
| 0.4 | Optional server startup, ownership checks and recovery | [#7](https://github.com/krishiv2489/serpantinum-openrgb/pull/7) |
| 0.5 | Device maps, keyboard matrices and named groups | [#8](https://github.com/krishiv2489/serpantinum-openrgb/pull/8) |
| 0.6 | Editable gradients, colour stops and more animation modes | [#9](https://github.com/krishiv2489/serpantinum-openrgb/pull/9) |
| 0.7 | Restore after login or wake and optional lighting rules | [#10](https://github.com/krishiv2489/serpantinum-openrgb/pull/10) |
| 0.8 | Settings, motion preferences and live preview controls | [#11](https://github.com/krishiv2489/serpantinum-openrgb/pull/11) |
| 1.0 | Scenes, favourites, quick controls and reconnect handling | [#12](https://github.com/krishiv2489/serpantinum-openrgb/pull/12) |

Milestones describe merged changes. See [release checks](TESTING.md#100-release-checks) for the distinction between automated coverage and live hardware checks.

## Prepare an update

1. Confirm the change against the [plugin guidelines](https://serpantinum.dev/plugins/guidelines). Keep the plugin ID stable. Review changed permissions and dependency hashes.
2. For a new plugin release, raise the [manifest](../serpantinum-plugin.json) version. Put the release at the top of the [changelog](../CHANGELOG.md) and update [release notes](RELEASE.md), including the tagged links and known limitations.
3. Verify the [setup instructions](SETUP.md) and [user guide](GUIDE.md). For visual changes, refresh the English [preview](../preview.png) and relevant screenshots. Identify sample devices and any substitute shell controls.
4. Run the [automated and live checks](TESTING.md) that apply. Capture failures and untested hardware in the PR. Check the manifest and linked installation in Serpantinum.
5. After merge, wait for [Checks](https://github.com/krishiv2489/serpantinum-openrgb/actions/workflows/checks.yml) on the exact `main` commit. Record its full SHA.

## Publish a reviewed commit

Checks have read-only repository access. A maintainer publishes releases separately. From a clean checkout of the tested commit, confirm that the version is new and that no matching tag or release exists. Create a draft with the authenticated GitHub CLI.

~~~sh
version=$(python3 -c 'import json; print(json.load(open("serpantinum-plugin.json"))["version"])') &&
commit=$(git rev-parse HEAD) &&
gh release create "v$version" --draft --target "$commit" \
  --title "OpenRGB for Serpantinum $version" --notes-file docs/RELEASE.md
~~~

Review the draft, target and links before publishing. Verify the published tag points to the tested commit. Never move an existing release tag.

The [Serpantinum publishing process](https://serpantinum.dev/plugins/publishing) reviews an exact commit. While a submission is pending, new pushes leave the review unchanged. Update the existing submission only if you intend to replace that commit. Once listed, higher versions on the default branch enter the registry's update review process.
