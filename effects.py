"""Direct-mode effects. One local client, one target and no shell frame timer."""

from __future__ import annotations

import json
import math
import os
from pathlib import Path
import re
import select
import sys
import time

if __name__ == "__main__":
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    sys.path.insert(0, str(Path.home() / ".local/share/krishiv.openrgb/python"))

from bridge import group_ids, identity, regions, resolve_group, supports

FRAME_INTERVAL = 1 / 20
EFFECTS = ("breathe", "wave", "spectrum")


class Unavailable(Exception):
    """Issue that can be resolved by reconnecting or changing the target."""


def parse_config(raw):
    data = json.loads(raw)
    if not isinstance(data, dict):
        raise ValueError
    group = group_ids(data["target"])
    if group and data["zone"]:
        raise ValueError
    if data.get("kind") not in EFFECTS or not (
        group or re.fullmatch("[0-9a-f]{64}", data["target"])
    ):
        raise ValueError
    if not re.fullmatch(r"(?:[0-9a-fA-F]{6}){1,16}", data["colours"]):
        raise ValueError
    if type(data["speed"]) is not int or not 1 <= data["speed"] <= 100:
        raise ValueError
    if not re.fullmatch(r"(?:(?:led|zone)-[0-9]+-[0-9a-f]{16})?", data["zone"]):
        raise ValueError
    rgb = bytes.fromhex(data["colours"])
    data["palette"] = [tuple(rgb[i : i + 3]) for i in range(0, len(rgb), 3)]
    return data


def sample(palette, position):
    x = (position % 1) * len(palette)
    i = int(x)
    a, b = palette[i % len(palette)], palette[(i + 1) % len(palette)]
    return tuple(round(l + (r - l) * (x - i)) for l, r in zip(a, b))


def frame(config, phase, count):
    palette = config["palette"]
    if config["kind"] == "breathe":
        factor = 0.54 + 0.46 * math.cos(2 * math.pi * phase)
        return [tuple(round(c * factor) for c in palette[0])] * count
    if config["kind"] == "spectrum":
        return [sample(palette, phase)] * count
    return [sample(palette, phase - i / count) for i in range(count)]


def resolve(client, config):
    from openrgb.utils import ModeColors

    matches = [d for d in client.devices if identity(d) == config["target"]]
    if len(matches) != 1:
        raise Unavailable("ambiguous" if matches else "missing")
    device = matches[0]
    direct = next(
        (
            i
            for i, m in enumerate(device.modes)
            if m.name.casefold() == "direct"
            and m.color_mode == ModeColors.PER_LED
            and supports(device, m)
        ),
        None,
    )
    if direct is None:
        raise Unavailable("unsupported")

    def part():
        if not config["zone"]:
            return device
        target = next(
            (obj for key, obj, _ in regions(device) if key == config["zone"]), None
        )
        if target is None:
            raise Unavailable("stale")
        return target

    target = part()
    if device.active_mode != direct:
        device.set_mode(direct)
        device.update()
        if device.active_mode != direct or identity(device) != config["target"]:
            raise Unavailable("unsupported")
        target = part()
    return target


def outputs(client, config):
    if not config["target"].startswith("group:"):
        return [Output(resolve(client, config))]
    devices, error = resolve_group(client, config["target"])
    if error:
        raise Unavailable(error)
    # Validate the entire group before selecting Direct on any controller.
    from openrgb.utils import ModeColors

    for device in devices:
        if not any(
            m.name.casefold() == "direct"
            and m.color_mode == ModeColors.PER_LED
            and supports(device, m)
            for m in device.modes
        ):
            raise Unavailable("unsupported")
        if config["kind"] == "wave" and len(device.leds) < 2:
            raise Unavailable("unsupported")
    return [
        Output(resolve(client, dict(config, target=identity(device))))
        for device in devices
    ]


class Output:
    def __init__(self, target):
        self.target = target
        self.count = len(target.leds) if hasattr(target, "leds") else 1
        self.last = None

    def draw(self, config, phase):
        from openrgb.utils import RGBColor

        pixels = frame(config, phase, self.count)
        if pixels == self.last:
            return False
        if self.count == 1:
            self.target.set_color(RGBColor(*pixels[0]), fast=True)
        else:
            self.target.set_colors([RGBColor(*c) for c in pixels], fast=True)
        self.last = pixels
        return True


def run(stream, connect, emit, preview=None):
    """Frame deadlines skip missed frames. Input and SDK notifications take priority."""
    client = output = config = None
    buffer = b""
    deadline = phase = 0.0
    preview_at = 0
    previous = time.monotonic()
    backoff = 1
    status = None

    def report(value):
        nonlocal status
        if status != value:
            emit(value)
            status = value

    def close():
        nonlocal client, output
        if client:
            try:
                client.disconnect()
            except Exception:
                pass
        client = output = None

    try:
        while True:
            watch = [stream]
            if client:
                watch.append(client.comms.sock)
            wait = (
                None
                if deadline is None or config is None
                else max(0, deadline - time.monotonic())
            )
            ready = select.select(watch, [], [], wait)[0]
            if stream in ready:
                chunk = os.read(stream.fileno(), 16384)
                if not chunk:
                    return
                buffer += chunk
                if len(buffer) > 65536:
                    raise ValueError
                if b"\n" not in buffer:
                    continue
                *lines, buffer = buffer.split(b"\n")
                new = parse_config(lines[-1])
                if config and (config["target"], config["zone"]) != (
                    new["target"],
                    new["zone"],
                ):
                    close()
                if not config or config["kind"] != new["kind"]:
                    phase = 0
                config = new
                previous = time.monotonic()
                deadline = previous
            # With fast writes there are no expected replies. A readable socket
            # means a topology change or disconnect. Discard every cached index.
            if client and client.comms.sock in ready:
                close()
                deadline = time.monotonic() + 0.5
                report("reconnecting")
                continue
            if not config or deadline is None or time.monotonic() < deadline:
                continue
            try:
                if client is None:
                    client = connect()
                    output = outputs(client, config)
                    previous = time.monotonic()
                    # Check for a queued stop or topology event before writing.
                    continue
                now = time.monotonic()
                period = 12 * (1 / 8) ** ((config["speed"] - 1) / 99)
                phase = (phase + (now - previous) / period) % 1
                previous = now
                changed = False
                for channel in output:
                    changed |= channel.draw(config, phase)
                if changed and preview and config.get("preview") and now >= preview_at:
                    preview_at = now + 0.1
                    preview(["#%02x%02x%02x" % rgb for rgb in output[0].last[:3]])
                report("streaming")
                backoff = 1
                # Black is a single write. Sleep until input or an SDK event.
                deadline = (
                    now + FRAME_INTERVAL
                    if any(any(p) for p in config["palette"])
                    else None
                )
            except Exception as exc:
                close()
                report(str(exc) if isinstance(exc, Unavailable) else "reconnecting")
                deadline = time.monotonic() + backoff
                backoff = min(30, backoff * 2)
    finally:
        close()


if __name__ == "__main__":

    def notify(status):
        print(json.dumps({"status": status}), flush=True)

    try:
        from openrgb import OpenRGBClient

        run(
            sys.stdin.buffer,
            lambda: OpenRGBClient(
                "127.0.0.1", 6742, "Serpantinum FX", protocol_version=3
            ),
            notify,
            lambda pixels: print(json.dumps({"pixels": pixels}), flush=True),
        )
    except ImportError:
        notify("dependency")
    except (KeyError, ValueError, TypeError):
        notify("invalid")
