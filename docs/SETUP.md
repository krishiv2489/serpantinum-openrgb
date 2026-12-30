# Install and maintain OpenRGB

[Home](../README.md) · [Update](#update) · [Troubleshooting](#troubleshooting) · [Removal](#removal)

If the bar icon is already there, run `serpantinum plugin info krishiv.openrgb` first. The **Source** and **Directory** lines tell you which copy the shell loads. Updating another checkout has no effect.

## Requirements

- A running [Serpantinum shell](https://serpantinum.dev/) with plugin API 1. Check with `serpantinum plugin --help`.
- [OpenRGB](https://openrgb.org/) with your devices visible and its local SDK server available on `127.0.0.1:6742`. The Python client uses protocol 3.
- Python 3.11 or newer and pip for the [pinned SDK client](../requirements.txt). Git is needed only for a linked checkout.

Use your distribution's packages. The [Arch and CachyOS instructions](../README.md#install-on-cachyos-or-arch) include the package names. Save your current OpenRGB profile first if you want to restore it later.

## Choose one installation

### Marketplace or GitHub

Use the marketplace entry if available, or install through Serpantinum from the repository.

~~~sh
serpantinum plugin install krishiv2489/serpantinum-openrgb
serpantinum plugin info krishiv.openrgb
~~~

Serpantinum selects the reviewed commit when the repository is listed. Otherwise it offers an unchecked version. Read the source and [permissions](../SECURITY.md) before confirming.

If prompted for the Python SDK, open the **Directory** shown by `info`, review [setup.sh](../setup.sh), then run this command there.

~~~sh
bash setup.sh --dependencies-only
~~~

The script validates the manifest, downloads the hash-pinned wheel through pip and installs it under `~/.local/share/krishiv.openrgb/python`. This is a one-time setup step for the current dependency version. The plugin works offline afterwards. This option preserves the installation source.

### Linked checkout

Choose this for development. Keep the folder in place. Serpantinum loads your working files, including uncommitted changes. If you have an installed copy, review [removal](#removal) before switching sources.

~~~sh
mkdir -p "$HOME/.local/src" &&
cd "$HOME/.local/src" &&
git clone https://github.com/krishiv2489/serpantinum-openrgb.git &&
cd serpantinum-openrgb
~~~

Review [setup.sh](../setup.sh) in that checkout. Run it without arguments to install the client, run a read-only scan and link the checkout.

~~~sh
bash setup.sh
~~~

An `offline` scan is expected before the first server launch. No permission is granted by the script.

## Connect OpenRGB

1. In **Settings → Plugins**, enable OpenRGB and grant **Run programs**. Allow **System** only if you want battery dimming.
2. Add **OpenRGB** in **Settings → Bar → General**. Click the icon.
3. Choose a single way to start the SDK server.

| Your setup | What to do |
| --- | --- |
| Native OpenRGB, usually closed | Enable **Start OpenRGB automatically**. The native `openrgb` command must support `--server-host` and `--server-port`. |
| OpenRGB already running, Flatpak or older builds | Start the SDK Server inside OpenRGB on `127.0.0.1:6742`. Leave the plugin's automatic startup off. |
| Existing server at login | Leave that server running. The plugin reuses it. |

Allow up to a minute for detection. Choose **Refresh** and verify your device appears. Select it before applying a colour. The initial **All compatible devices** option can affect more than one peripheral. See [startup and recovery](GUIDE.md#automatic-startup) for what happens on wake.

If sync or restore is waiting for the server, background scans retry after 4, 8, 16 and then 30 seconds. Open the editor to scan immediately. While it stays open, failed scans retry every 4 seconds.

## Update

Check the source first.

~~~sh
serpantinum plugin info krishiv.openrgb
~~~

**GitHub or marketplace.** Let the shell handle the update.

~~~sh
serpantinum plugin update krishiv.openrgb
~~~

**Linked checkout.** Open the actual source folder, then check your branch and local edits.

~~~sh
git status --short --branch
git remote -v
~~~

For a clean checkout tracking this repository's `main`, run the following in that folder. Commit or stash any work you intend to keep before updating. If a fast-forward fails, stop and inspect the changes. Re-linking the old files cannot complete a failed pull.

~~~sh
git pull --ff-only origin main &&
serpantinum plugin validate .
~~~

Serpantinum watches linked files. If the bar still shows the previous version, reload the plugin and confirm the version and directory.

~~~sh
serpantinum plugin disable krishiv.openrgb &&
serpantinum plugin enable krishiv.openrgb &&
serpantinum plugin info krishiv.openrgb
~~~

If the SDK requirement has changed, run `bash setup.sh --dependencies-only` from the active copy. Avoid unlinking for routine updates. It forgets your settings.

## Troubleshooting

Start with the popup message. Check the plugin state and run the read-only scan from the active plugin directory.

~~~sh
serpantinum plugin info krishiv.openrgb
serpantinum plugin logs krishiv.openrgb
python3 -I bridge.py scan
~~~

| Symptom | First check |
| --- | --- |
| Run programs blocked | Enable the permission in **Settings → Plugins → OpenRGB**. |
| Missing Python SDK or `dependency` | Run `bash setup.sh --dependencies-only` as your desktop user and refresh. |
| `offline` or OpenRGB already open | Check the [startup method](#connect-openrgb). The plugin avoids launching a second instance. |
| No devices or `empty` | Check detection in OpenRGB itself. Verify the distribution's OpenRGB udev rules and reconnect the hardware. |
| Device listed twice | Test each entry separately and [choose one mouse controller](GUIDE.md#modes-and-zones) if both address the same hardware. |
| Missing zone, disabled mode or partial result | Refresh after reconnecting. Test one device in **All zones**. Check the mode in OpenRGB and close other effects software. |
| Request timed out | One-shot requests expire after 15 seconds. Wait for OpenRGB to finish detection and try one device at a time. |
| Lights change on wake | Check both **Follow shell theme** and **Restore lighting at login and wake**. Sync takes priority. |
| Plugin enabled but no icon | Check the bar layout. Try `serpantinum plugin popup krishiv.openrgb lights open` to isolate the editor from the bar. |

For a [bug report](https://github.com/krishiv2489/serpantinum-openrgb/issues/new/choose), share the status and relevant mode names. Keep device fingerprints, serial numbers, profile names, account paths and exported scenes private.

## Removal

To pause the plugin and retain settings, use `serpantinum plugin disable krishiv.openrgb`. This stops a server launched by the plugin, which can disconnect other clients using it.

To remove it permanently, first save any scenes you want to keep. Both commands below forget plugin settings. Choose only the one matching your source.

| Source | Command |
| --- | --- |
| Marketplace or GitHub | `serpantinum plugin remove krishiv.openrgb` |
| Linked checkout | `serpantinum plugin unlink krishiv.openrgb` |

Your Git checkout and the separate SDK directory at `~/.local/share/krishiv.openrgb/python` remain on disk. See the [Serpantinum command reference](https://serpantinum.dev/plugins/commands) for details.
