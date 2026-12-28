"""One request per invocation. Only talk to the local OpenRGB SDK."""
import hashlib
import json
from pathlib import Path
import re
import shutil
import signal
import sys


def identity(device):
    meta = device.metadata
    fields = [int(device.type), device.name, meta.vendor, meta.serial, meta.location]
    return hashlib.sha256(json.dumps(fields).encode()).hexdigest()


def key(kind, index, *fields):
    # Reject cached selections after a controller changes its layout.
    digest = hashlib.sha256(json.dumps(fields).encode()).hexdigest()[:16]
    return f"{kind}-{index}-{digest}"


def regions(device):
    zones = getattr(device, "zones", [])
    for i, zone in enumerate(zones):
        if zone.leds:
            yield key("zone", i, zone.name, len(zone.leds)), zone, zone.name or f"Zone {i + 1}"
    # A mouse may expose three addressable LEDs as one logical zone.
    if len(zones) <= 1 and 1 < len(device.leds) <= 32:
        for i, led in enumerate(device.leds):
            yield key("led", i, led.name, len(device.leds)), led, f"{i + 1} · {led.name}"


def modes(device):
    from openrgb.utils import ModeColors
    for i, mode in enumerate(device.modes):
        yield {
            "id": key("mode", i, mode.name, getattr(mode, "value", i)),
            "name": mode.name,
            "colour": supports(device, mode),
            "perLed": mode.color_mode == ModeColors.PER_LED and bool(device.leds),
        }


def snapshot(device):
    active = device.active_mode
    return {
        "active": device.modes[active].name if 0 <= active < len(device.modes) else "",
        "pixels": [f"#{c.red:02x}{c.green:02x}{c.blue:02x}"
                   for c in getattr(device, "colors", [])[:3]] if len(device.leds) == 3 else [],
    }


def is_mouse(device):
    from openrgb.utils import DeviceType
    return device.type == DeviceType.MOUSE


def group_devices(devices, preferred):
    """Do not visit an identical SDK entry twice. Alias preference is opt-in."""
    seen = set()
    for device in devices:
        uid = identity(device)
        if preferred and is_mouse(device) and uid != preferred:
            continue
        location = (device.metadata.location or "").strip()
        hardware = (int(device.type), location) if "/dev/" in location else uid
        if hardware not in seen:
            seen.add(hardware)
            yield device


def describe(device):
    options = list(modes(device))
    return {
        **snapshot(device), "mouse": is_mouse(device),
        "id": identity(device), "name": device.name, "modes": options, "ledCount": len(device.leds),
        "zones": [{"id": token, "name": label, "count": len(getattr(part, "leds", [part])),
                   "led": token.startswith("led-")}
                  for token, part, label in regions(device)]
                 if any(m["perLed"] for m in options) else [],
    }


def inventory(client):
    return {
        "devices": [describe(d) for d in client.devices],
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


def gradient_colors(start, end, count):
    """Interpolate in RGB, including both endpoints when space allows."""
    from openrgb.utils import RGBColor
    a = (start.red, start.green, start.blue)
    b = (end.red, end.green, end.blue)
    span = max(1, count - 1)
    return [RGBColor(*(round(x + (y - x) * i / span) for x, y in zip(a, b)))
            for i in range(count)]


def scoped(device, color, mode_id, zone_id, palette):
    """Apply a native mode or a bounded addressable write to one controller."""
    gradient = mode_id == "gradient"
    if gradient:
        if len(palette) != 2:
            return "invalid"
        mode_id = ""
    options = list(modes(device))
    region = device
    if zone_id:
        region = next((part for token, part, _ in regions(device) if token == zone_id), None)
        if region is None:
            return "stale"
    if mode_id:
        index = next((i for i, m in enumerate(options) if m["id"] == mode_id), None)
        if index is None:
            return "stale"
    else:
        candidates = [i for i, m in enumerate(options) if m["perLed"]]
        if not candidates:
            return "unsupported"
        index = min(candidates, key=lambda i: (
            options[i]["name"].casefold() != "direct",
            i != device.active_mode,
            options[i]["name"].casefold() != "static",
        ))
    mode = options[index]
    if (zone_id or palette) and not mode["perLed"]:
        return "unsupported"
    if palette and not getattr(region, "leds", None):
        return "unsupported"
    if index != device.active_mode:
        device.set_mode(index)
        if device.active_mode != index:
            return "failed"
    if not mode["colour"]:
        return "native"
    if palette:
        n = len(region.leds)
        colors = (gradient_colors(*palette, n) if gradient else
                  [palette[i * len(palette) // n] for i in range(n)])
        region.set_colors(colors)
    else:
        region.set_color(color)
    return "sent"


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
    preferred = ""
    if len(args) == 4 and args[:2] == ["paint", "all"]:
        preferred = args[3]
        if not re.fullmatch("[0-9a-f]{64}", preferred):
            return {"status": "invalid"}
        args = args[:3]
    if len(args) not in (3, 6) or args[0] != "paint" or not re.fullmatch("[0-9a-fA-F]{6}", args[2]):
        return {"status": "invalid"}
    devices = [d for d in client.devices if args[1] == "all" or identity(d) == args[1]]
    if args[1] == "all":
        if preferred and not any(is_mouse(d) and identity(d) == preferred for d in devices):
            return {"status": "missing"}
        devices = list(group_devices(devices, preferred))
    if not devices:
        return {"status": "missing"}
    if args[1] != "all" and len(devices) > 1:
        return {"status": "ambiguous"}
    color = RGBColor(*bytes.fromhex(args[2]))
    if len(args) == 6:
        mode, zone, series = args[3:]
        if args[1] == "all" or not (mode or zone or series):
            return {"status": "invalid"}
        if series and not re.fullmatch(r"(?:[0-9a-fA-F]{6}){2,16}", series):
            return {"status": "invalid"}
        palette = [RGBColor(*bytes.fromhex(series[i:i + 6])) for i in range(0, len(series), 6)]
        status = scoped(devices[0], color, mode, zone, palette)
        return {"status": status, **snapshot(devices[0])}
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
    result = {"status": status, "sent": sent, "total": len(devices)}
    if len(devices) == 1:
        result.update(snapshot(devices[0]))
    return result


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
        return {"status": "offline", "localBinary": bool(shutil.which("openrgb"))}
    except Exception:
        return {"status": "failed"}


if __name__ == "__main__":
    signal.alarm(15)
    result = main(sys.argv[1:])
    print(json.dumps(result), flush=True)
