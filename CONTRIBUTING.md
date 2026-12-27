# Contributing

Use a topic branch and keep each pull request focused on one behaviour. For a device fix, record the advertised mode and reproduce the issue with a small anonymised fixture. Never commit device dumps, profile contents or serial numbers.

## Local checks

~~~bash
python3 -m venv ../openrgb-dev-env
source ../openrgb-dev-env/bin/activate
python -m pip install -r requirements.txt
python -B -m unittest discover -s tests -v
bash -n setup.sh
~~~

The tests use loopback on an ephemeral port. They do not change your lighting. Keep the virtual environment outside the plugin folder when linking the checkout to Serpantinum.

## Review criteria

- Keep one-shot operations in bridge.py, frame scheduling in effects.py and user intent in Main.qml. A second monitor must not duplicate lighting commands.
- Use the shell SDK for controls and add each new label to i18n/en.json.
- Handle revoked permissions and stale targets. Never silently expand the target to all devices.
- Run the [live checks](docs/TESTING.md) that apply to the change. Identify any skipped checks.
