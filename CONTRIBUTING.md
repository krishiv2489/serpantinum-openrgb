# Contributing to OpenRGB for Serpantinum

For installation help, see [setup and troubleshooting](docs/SETUP.md). For sensitive reports, follow the [security policy](SECURITY.md).

## Report a problem or suggest a feature

[Choose an issue form](https://github.com/krishiv2489/serpantinum-openrgb/issues/new/choose). For a device problem, include the model, mode, zone and whether the same change works directly in OpenRGB. A small anonymised example is more useful than a full device scan. Remove serials, device fingerprints, profile names and personal paths.

## Find the right file

| Area | Start here |
| --- | --- |
| Bar icon and popups | [BarRGB.qml](BarRGB.qml), [Lights.qml](Lights.qml), [QuickLights.qml](QuickLights.qml) |
| Selection, sync and recovery | [Main.qml](Main.qml), [LightingRules.qml](LightingRules.qml), [LightingStore.qml](LightingStore.qml) |
| SDK discovery and one-shot writes | [bridge.py](bridge.py) |
| Effect playback | [EffectStream.qml](EffectStream.qml), [effects.py](effects.py) |
| Local server startup | [ManagedServer.qml](ManagedServer.qml), [server.py](server.py) |
| Plugin settings and labels | [Manifest](serpantinum-plugin.json), [English strings](i18n/en.json) |

Keep the plugin entry points at the repository root. Read the [product requirements](docs/PRD.md) and [technical design](docs/TRD.md) for the intended behaviour.

## Test a change

Use a topic branch. Keep the virtual environment outside the checkout so it stays out of linked installations. From the repository root on Linux, use Python 3.11 or later.

~~~sh
python3 -m venv ../openrgb-dev-env
source ../openrgb-dev-env/bin/activate
python -m pip install --require-hashes --only-binary=:all: -r requirements.txt
bash -n setup.sh
python -B -m unittest discover -s tests -v
~~~

The suite uses fixtures and temporary loopback ports. It needs no running shell or RGB hardware. For QML changes, run the same offscreen interaction test as CI with Python 3.13.

~~~sh
python -m pip install PySide6-Essentials==6.12.1
python tests/live_popup.py
~~~

To test on your desktop, read the [linked checkout instructions](docs/SETUP.md#linked-checkout) first. Linked changes load into your running shell. Use a separate test configuration for checks that delete settings or change hardware.

## Open a pull request

- Keep one behavioural change per PR and add a regression test for a bug fix. If a device is missing or ambiguous, preserve the requested scope and report the problem.
- Use Serpantinum controls and translated labels. Keep hardware operations in the shared controller and helpers. Opening another bar or preview must never duplicate writes.
- Explain any new permissions, commands, stored data or changes to startup behaviour. Update the [user guide](docs/GUIDE.md) for changes to controls.
- List automated and [live checks](docs/TESTING.md) separately. Include light and dark screenshots for visible changes when available. State what you could not verify.

Maintainers can use the [implementation history and release checklist](docs/IMPLEMENTATION-PLAN.md) when preparing an update.
