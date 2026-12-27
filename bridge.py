"""One request per invocation. Only talk to the local OpenRGB SDK."""
import hashlib
import json
from pathlib import Path
import re
import signal
import sys


def identity(device):
    meta = device.metadata
    fields = [int(device.type), device.name, meta.vendor, meta.serial, meta.location]
    return hashlib.sha256(json.dumps(fields).encode()).hexdigest()


def inventory(client):
    return {
        "devices": [{"id": identity(d), "name": d.name} for d in client.devices],
        "profiles": [p.name for p in client.profiles],
    }


def supports(device, mode):
    from openrgb.utils import ModeColors
    if mode.color_mode == ModeColors.PER_LED:
        return bool(device.leds)
    return (mode.color_mode == ModeColors.MODE_SPECIFIC
            and mode.colors is not None and bool(mode.colors_max))


def paint(device, color):
    # set_color alone can silently do nothing on automatic effects.
    for name in ("direct", "static"):
        match = next((i for i, m in enumerate(device.modes)
                      if m.name.casefold() == name and supports(device, m)), None)
        if match is not None:
            if device.active_mode != match:
                device.set_mode(match)
                if device.active_mode != match:
                    return False
            break
    if not 0 <= device.active_mode < len(device.modes):
        return False
    if not supports(device, device.modes[device.active_mode]):
        return False
    device.set_color(color)
    return True


def execute(client, args):
    from openrgb.utils import RGBColor
    if args == ["scan"]:
        return dict(status="ready", **inventory(client))
    if len(args) == 2 and args[0] == "profile":
        matches = [p for p in client.profiles if p.name == args[1]]
        if len(matches) != 1:
            return {"status": "missingProfile"}
        client.load_profile(matches[0])
        return {"status": "profileSent"}
    if len(args) != 3 or args[0] != "paint" or not re.fullmatch("[0-9a-fA-F]{6}", args[2]):
        return {"status": "invalid"}
    devices = [d for d in client.devices if args[1] == "all" or identity(d) == args[1]]
    if not devices:
        return {"status": "missing"}
    if args[1] != "all" and len(devices) > 1:
        return {"status": "ambiguous"}
    color = RGBColor(*bytes.fromhex(args[2]))
    sent = failed = 0
    for device in devices:
        try:
            sent += int(paint(device, color))
        except Exception:
            failed += 1
    if sent == len(devices):
        status = "sent"
    elif sent:
        status = "partial"
    else:
        status = "failed" if failed else "unsupported"
    return {"status": status, "sent": sent, "total": len(devices)}


def main(args):
    packages = Path.home() / ".local/share/krishiv.openrgb/python"
    if packages.is_dir():
        sys.path.insert(0, str(packages))
    try:
        from openrgb import OpenRGBClient
    except ImportError:
        return {"status": "dependency"}
    try:
        client = OpenRGBClient("127.0.0.1", 6742, "Serpantinum", protocol_version=3)
        try:
            return execute(client, args)
        finally:
            client.disconnect()
    except ConnectionRefusedError:
        return {"status": "offline"}
    except Exception:
        return {"status": "failed"}


if __name__ == "__main__":
    signal.alarm(15)
    result = main(sys.argv[1:])
    print(json.dumps(result), flush=True)
