"""One request per invocation. Only talk to the local OpenRGB SDK."""
import hashlib
import json
from pathlib import Path
import re
import shutil
import select
import signal
import socket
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
    # Keep the original LED tokens for existing saved mouse selections.
    if 1 < len(device.leds) <= 512:
        for i, led in enumerate(device.leds):
            name = getattr(led, "name", "") or ""
            yield key("led", i, name, len(device.leds)), led, f"{i + 1} · {name[:64]}"


def modes(device):
    from openrgb.utils import ModeColors
    for i, mode in enumerate(device.modes):
        yield {
            "id": key("mode", i, mode.name, getattr(mode, "value", i)),
            "name": mode.name,
            "colour": supports(device, mode),
            "perLed": mode.color_mode == ModeColors.PER_LED and bool(device.leds),
        }


def layout_id(device):
    # LED names and zone boundaries can change even with an unchanged serial.
    labels = [getattr(led, "name", "") for led in device.leds]
    boundaries = [(zone.name, len(zone.leds)) for zone in getattr(device, "zones", ())]
    return hashlib.sha256(json.dumps([labels, boundaries]).encode()).hexdigest()


def capture(device):
    """Only capture modes the SDK can reproduce from their reported colours."""
    active = device.active_mode
    if not 0 <= active < len(device.modes):
        return None
    option = list(modes(device))[active]
    if option["perLed"]:
        colors = getattr(device, "colors", None)
        if not colors or not 1 <= len(colors) == len(device.leds) <= 512:
            return None
    elif option["colour"]:
        colors = getattr(device.modes[active], "colors", None)
        if not colors or not all(hasattr(c, "red") for c in colors) or len(colors) > 512:
            return None
    else:
        colors = []
    return {"id": identity(device), "layout": layout_id(device), "mode": option["id"],
            "rgb": "".join(f"{c.red:02x}{c.green:02x}{c.blue:02x}" for c in colors)}


def apply_scene(client, raw):
    """Validate the entire scene before changing a mode. No positional fallback."""
    from openrgb.utils import RGBColor
    if not isinstance(raw, str) or len(raw) > 60000:
        return {"status": "invalid"}
    try:
        rows = json.loads(raw)
    except (ValueError, RecursionError):
        return {"status": "invalid"}
    if not isinstance(rows, list) or not 1 <= len(rows) <= 16:
        return {"status": "invalid"}
    plan = []
    for row in rows:
        if (not isinstance(row, dict) or set(row) != {"id", "layout", "mode", "rgb"}
                or not all(isinstance(v, str) for v in row.values())
                or not re.fullmatch("[a-f0-9]{64}", row["id"])
                or not re.fullmatch("(?:[a-f0-9A-F]{6}){0,512}", row["rgb"])):
            return {"status": "invalid"}
        matches = [d for d in client.devices if identity(d) == row["id"]]
        if len(matches) != 1:
            return {"status": "ambiguous" if matches else "missing"}
        device = matches[0]
        options = list(modes(device))
        index = next((i for i, m in enumerate(options) if m["id"] == row["mode"]), None)
        if index is None or layout_id(device) != row["layout"]:
            return {"status": "stale"}
        selected = options[index]
        expected = (len(device.leds) if selected["perLed"] else
                    len(device.modes[index].colors) if selected["colour"] else 0)
        if expected * 6 != len(row["rgb"]) or (selected["colour"] and not expected):
            return {"status": "stale"}
        rgb = bytes.fromhex(row["rgb"])
        plan.append((device, index, [RGBColor(*rgb[i:i+3]) for i in range(0, len(rgb), 3)]))
    if len(list(group_devices([item[0] for item in plan], ""))) != len(plan):
        return {"status": "ambiguous"}
    sent = 0
    for (device, index, colors), row in zip(plan, rows, strict=True):
        try:
            if (not select_mode(device, index) or identity(device) != row["id"]
                    or layout_id(device) != row["layout"]):
                break
            if colors:
                device.set_colors(colors)
            sent += 1
        except Exception:
            break
    status = "sent" if sent == len(plan) else "partial" if sent else "failed"
    return {"status": status, "sent": sent, "total": len(plan)}


def snapshot(device):
    active = device.active_mode
    return {
        "record": capture(device),
        "active": device.modes[active].name if 0 <= active < len(device.modes) else "",
        "pixels": [f"#{c.red:02x}{c.green:02x}{c.blue:02x}"
                   for c in (getattr(device, "colors", None) or [])[:512]],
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


def layout_kind(device):
    from openrgb.utils import DeviceType
    kinds = {0:"board", 1:"ram", 2:"gpu", 3:"fan", 4:"strip", 5:"keyboard",
             6:"mouse", 7:"mousepad", 8:"headset", 18:"keyboard"}
    kind = kinds.get(int(device.type), "generic")
    if (device.type in (DeviceType.ACCESSORY, DeviceType.UNKNOWN, DeviceType.CASE)
            and re.search(r"\bfans?\b", device.name, re.I)):
        return "fan"
    return kind


def matrix_layout(device):
    """Only trust complete, bounded, unambiguous keyboard matrices."""
    for zone in getattr(device, "zones", []):
        grid = getattr(zone, "matrix_map", None)
        if not grid or len(grid) > 16 or not grid[0] or len(grid[0]) > 40:
            continue
        if any(len(row) != len(grid[0]) for row in grid):
            continue
        indices = [n for row in grid for n in row if n is not None]
        if not indices or any(type(n) is not int for n in indices):
            continue
        ids = [getattr(led, "id", i) for i, led in enumerate(zone.leds)]
        if any(type(i) is not int or not 0 <= i < len(device.leds) for i in ids):
            continue
        if len(set(ids)) != len(ids):
            continue
        if sorted(indices) == list(range(len(ids))):
            return [[ids[n] if n is not None else None for n in row] for row in grid]
        if sorted(indices) == sorted(ids):
            return grid
    return []


def group_ids(target):
    if not re.fullmatch(r"group:[0-9a-f]{64}(?:,[0-9a-f]{64}){1,15}", target):
        return []
    ids = target[6:].split(",")
    return ids if len(set(ids)) == len(ids) else []


def resolve_group(client, target):
    ids = group_ids(target)
    if not ids:
        return [], "invalid"
    devices = []
    for uid in ids:
        matches = [d for d in client.devices if identity(d) == uid]
        if len(matches) != 1:
            return [], "ambiguous" if matches else "missing"
        devices.append(matches[0])
    if len(list(group_devices(devices, ""))) != len(devices):
        return [], "ambiguous"
    return devices, ""


def describe(device):
    options = list(modes(device))
    kind = layout_kind(device)
    return {
        "layout": layout_id(device), "kind": kind, "matrix": matrix_layout(device) if kind == "keyboard" else [],
        **snapshot(device), "mouse": is_mouse(device),
        "id": identity(device), "name": device.name, "modes": options, "ledCount": len(device.leds),
        "zones": [{"id": token, "name": label, "count": len(getattr(part, "leds", [part])),
                   "led": token.startswith("led-"),
                   "indices": [led.id for led in getattr(part, "leds", [])[:512]
                               if hasattr(led, "id") and 0 <= led.id < 512]}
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


def select_mode(device, index):
    if index == device.active_mode:
        return True
    device.set_mode(index)
    # The pinned SDK may optimistically set active_mode after a mode timeout.
    if hasattr(device, "update"):
        device.update()
    return device.active_mode == index


def paint(device, color):
    # set_color alone can silently do nothing on automatic effects.
    for name in ("direct", "static"):
        match = next((i for i, m in enumerate(device.modes)
                      if m.name.casefold() == name and supports(device, m)), None)
        if match is not None:
            if not select_mode(device, match):
                return False
            break
    if not 0 <= device.active_mode < len(device.modes):
        return False
    if not supports(device, device.modes[device.active_mode]):
        return False
    device.set_color(color)
    return True


def gradient_colors(start, end, count):
    return ramp_colors([start, end], count)


def ramp_colors(stops, count):
    """Sample evenly spaced stops, preserving the exact endpoints."""
    from openrgb.utils import RGBColor
    colors = []
    span = max(1, count - 1)
    for i in range(count):
        segment, weight = divmod(i * (len(stops) - 1), span)
        a, b = stops[segment], stops[min(segment + 1, len(stops) - 1)]
        colors.append(RGBColor(*(round(x + (y - x) * weight / span)
                                 for x, y in zip((a.red, a.green, a.blue), (b.red, b.green, b.blue), strict=True))))
    return colors


def scoped(device, color, mode_id, zone_id, palette):
    """Apply a native mode or a bounded addressable write to one controller."""
    gradient = mode_id == "gradient"
    if gradient:
        if not 2 <= len(palette) <= 5:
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
        if not select_mode(device, index):
            return "failed"
        if zone_id:
            region = next((part for token, part, _ in regions(device) if token == zone_id), None)
            if region is None:
                return "stale"
    if not mode["colour"]:
        return "native"
    if palette:
        n = len(region.leds)
        colors = (ramp_colors(palette, n) if gradient else
                  [palette[i * len(palette) // n] for i in range(n)])
        region.set_colors(colors)
    else:
        region.set_color(color)
    return "sent"


def execute(client, args):
    from openrgb.utils import RGBColor
    if len(args) == 2 and args[0] == "scene":
        return apply_scene(client, args[1])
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
    grouped = args[1].startswith("group:")
    if grouped:
        devices, error = resolve_group(client, args[1])
        if error:
            return {"status": error}
    else:
        devices = [d for d in client.devices if args[1] == "all" or identity(d) == args[1]]
    if args[1] == "all":
        if preferred and not any(is_mouse(d) and identity(d) == preferred for d in devices):
            return {"status": "missing"}
        devices = list(group_devices(devices, preferred))
    if not devices:
        return {"status": "missing"}
    if not grouped and args[1] != "all" and len(devices) > 1:
        return {"status": "ambiguous"}
    color = RGBColor(*bytes.fromhex(args[2]))
    if len(args) == 6:
        mode, zone, series = args[3:]
        if args[1] == "all" or not (mode or zone or series):
            return {"status": "invalid"}
        if series and not re.fullmatch(r"(?:[0-9a-fA-F]{6}){2,16}", series):
            return {"status": "invalid"}
        palette = [RGBColor(*bytes.fromhex(series[i:i + 6])) for i in range(0, len(series), 6)]
        if not grouped:
            status = scoped(devices[0], color, mode, zone, palette)
            return {"status": status, **snapshot(devices[0])}
        if zone or mode not in ("", "gradient") or not palette or (mode == "gradient" and not 2 <= len(palette) <= 5):
            return {"status": "invalid"}
        if any(len(d.leds) < 2 or not any(m["perLed"] for m in modes(d)) for d in devices):
            return {"status": "unsupported"}
    else:
        palette = []
    sent = failed = 0
    for device in devices:
        try:
            if palette:
                sent += int(scoped(device, color, mode, "", palette) == "sent")
            else:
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


def wait_for_inventory(sock):
    """An idle SDK client expects only list changes or a disconnected peer."""
    select.select([sock], [], [])
    try:
        return "changed" if sock.recv(1, socket.MSG_PEEK) else "disconnected"
    except OSError:
        return "disconnected"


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
            if args == ["watch"]:
                # The idle SDK connection has no outstanding requests. A readable
                # socket signals a topology change or EOF. Rescan on a new client.
                signal.alarm(0)
                return {"status": wait_for_inventory(client.comms.sock)}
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
