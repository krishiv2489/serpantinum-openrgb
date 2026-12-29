import json
from pathlib import Path
import socketserver
import struct
import threading
from types import SimpleNamespace as Obj
import unittest
from unittest.mock import Mock

from openrgb import OpenRGBClient, utils as u
import bridge


def device(name="Mouse", mode=u.ModeColors.PER_LED):
    return Obj(type=5, name=name, metadata=Obj(serial="test", vendor="", location="usb"),
               modes=[Obj(name="Direct", color_mode=mode)], leds=[1], active_mode=0,
               set_color=Mock())


class BridgeTests(unittest.TestCase):
    def setUp(self):
        self.mouse = device()
        self.key = bridge.identity(self.mouse)
        self.client = Obj(devices=[self.mouse], profiles=[], load_profile=Mock())

    def call(self, *args):
        return bridge.execute(self.client, list(args))["status"]

    def test_scan(self):
        self.assertEqual(self.call("scan"), "ready")
        self.mouse.set_color.assert_not_called()
        self.assertNotIn('"test"', json.dumps(bridge.inventory(self.client)))

    def test_reordered(self):
        keyboard = device("Keys")
        self.client.devices.insert(0, keyboard)
        self.assertEqual(self.call("paint", self.key, "ff0099"), "sent")
        self.mouse.set_color.assert_called_once_with(u.RGBColor(255, 0, 153))
        keyboard.set_color.assert_not_called()

    def test_duplicate(self):
        self.client.devices.append(device())
        self.assertEqual(self.call("paint", self.key, "000000"), "ambiguous")
        self.mouse.set_color.assert_not_called()

    def test_removed(self):
        self.client.devices = [device("Keys")]
        self.assertEqual(self.call("paint", self.key, "aaaaaa"), "missing")
        self.client.devices[0].set_color.assert_not_called()

    def test_invalid(self):
        for color in ("abc", "1234567", "#123456", "red", "000000;"):
            self.assertEqual(self.call("paint", "all", color), "invalid")
        self.mouse.set_color.assert_not_called()

    def test_partial(self):
        self.client.devices.append(device("Keys", u.ModeColors.NONE))
        self.assertEqual(self.call("paint", "all", "000000"), "partial")

    def test_mode(self):
        self.mouse.modes.insert(0, Obj(name="Rainbow", color_mode=u.ModeColors.NONE))
        self.mouse.set_mode = lambda i: setattr(self.mouse, "active_mode", i)
        self.assertEqual(self.call("paint", self.key, "abcdef"), "sent")
        self.assertEqual(self.mouse.active_mode, 1)

    def test_unsupported(self):
        self.mouse.leds = []
        self.assertEqual(self.call("paint", "all", "aaaaaa"), "unsupported")

    def test_profile(self):
        self.client.profiles = [u.Profile("Night sky")]
        self.assertEqual(self.call("profile", "Night"), "missingProfile")
        self.assertEqual(self.call("profile", "Night sky"), "profileSent")
        self.client.load_profile.assert_called_once_with(self.client.profiles[0])

    def test_manifest(self):
        root = Path(__file__).resolve().parents[1]
        manifest = json.loads((root / "serpantinum-plugin.json").read_text())
        strings = json.loads((root / "i18n/en.json").read_text())
        contributions = manifest["contributes"]
        for path in (manifest["main"], contributions["barModules"][0]["face"],
                     contributions["popups"][0]["file"]):
            self.assertTrue((root / path).is_file())
        self.assertEqual(manifest["permissions"], ["exec", "system"])
        for key in ("name", "description", "tint"):
            self.assertIn(key, strings)


class Fixture(socketserver.StreamRequestHandler):
    def handle(self):
        while header := self.rfile.read(16):
            magic, index, kind, size = struct.unpack("<4sIII", header)
            payload = self.rfile.read(size)
            controllers = getattr(self.server, "controllers", [self.server.controller])
            if kind == 40:
                reply = struct.pack("<I", 3)
            elif kind == 0:
                reply = struct.pack("<I", len(controllers))
            elif kind == 1:
                reply = controllers[index]
            elif kind == 150:
                profiles = struct.pack("<H", 1) + u.pack_string("Night")
                reply = struct.pack("<I", len(profiles)+4) + profiles
            else:
                if kind == 1050 and hasattr(self.server, "frames"):
                    self.server.frames.append((index, payload))
                self.server.writes.append((kind, payload))
                continue
            self.wfile.write(struct.pack("<4sIII", magic, index, kind, len(reply)) + reply)


class ProtocolTests(unittest.TestCase):
    def test_local_wire(self):
        mode = u.ModeData(0, "Direct", 0, u.ModeFlags.HAS_PER_LED_COLOR,
                          None, None, None, None, None, None, None, None,
                          None, u.ModeColors.PER_LED, None)
        data = u.ControllerData("Mouse", u.MetaData("Maker", "Test", "1", "s", "usb"),
                                u.DeviceType.MOUSE, [u.LEDData(str(i), i) for i in range(3)],
                                [u.ZoneData("Shell", u.ZoneType.LINEAR, 3, 3, 3, 0, 0)],
                                [mode], [u.RGBColor(0, 0, 0)] * 3, 0)
        with socketserver.TCPServer(("127.0.0.1", 0), Fixture) as server:
            server.controller = data.pack(3)
            server.writes = []
            thread = threading.Thread(target=server.handle_request, daemon=True)
            thread.start()
            client = OpenRGBClient(*server.server_address, protocol_version=3)
            try:
                listing = bridge.execute(client, ["scan"])
                self.assertEqual(listing["profiles"], ["Night"])
                key = listing["devices"][0]["id"]
                self.assertEqual(bridge.execute(client, ["paint", key, "ab1234"])["status"], "sent")
                zones = listing["devices"][0]["zones"]
                self.assertEqual(len(zones), 4)
                for zone, rgb in [(zones[0], "aabbcc"), (zones[2], "112233")]:
                    result = bridge.execute(client, ["paint", key, rgb, "", zone["id"], ""])
                    self.assertEqual(result["status"], "sent")
                record = listing["devices"][0]["record"]
                record["rgb"] = "ff000000ff000000ff"
                result = bridge.execute(client, ["scene", json.dumps([record])])
                self.assertEqual(result["status"], "sent")
                bridge.execute(client, ["profile", "Night"])
            finally:
                client.disconnect()
                thread.join(2)
            writes = dict(server.writes)
            self.assertEqual(next(payload for kind, payload in server.writes if kind == 1050)[-4:],
                             bytes.fromhex("ab123400"))
            self.assertEqual(writes[1050][-12:], bytes.fromhex("ff00000000ff00000000ff00"))
            self.assertEqual(writes[1051][4:], struct.pack("<iH", 0, 3) + bytes.fromhex("aabbcc00") * 3)
            self.assertEqual(writes[1052], struct.pack("<i", 1) + bytes.fromhex("11223300"))
            self.assertEqual(sum(k == 1050 for k, _ in server.writes), 2)
            self.assertIn(b"Night", writes[152])
