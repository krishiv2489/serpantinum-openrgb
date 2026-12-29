"""Scene round trips, preflight guarantees and live protocol replay."""

import json
import socket
import unittest
from types import SimpleNamespace as Obj
from unittest.mock import Mock

from openrgb import utils as u

import bridge
from test_devices import controller


class SceneTests(unittest.TestCase):
    def setUp(self):
        self.mouse = controller("Mouse", u.DeviceType.MOUSE, 3)
        self.keys = controller("Keys", u.DeviceType.KEYBOARD, 24)
        self.client = Obj(devices=[self.mouse, self.keys])
        self.mouse.colors = [u.RGBColor(i, 7, 25) for i in (0, 128, 255)]
        self.scene = [bridge.capture(d) for d in self.client.devices]

    def apply(self, data=None):
        return bridge.execute(self.client, ["scene", json.dumps(self.scene if data is None else data)])

    def test_sdk_change_and_disconnect_are_distinct(self):
        a, b = socket.socketpair()
        with a, b:
            b.sendall(b"ORGB")
            self.assertEqual(bridge.wait_for_inventory(a), "changed")
            self.assertEqual(a.recv(4), b"ORGB")
            b.close()
            self.assertEqual(bridge.wait_for_inventory(a), "disconnected")

    def test_unconfirmed_mode_prevents_write(self):
        self.mouse.active_mode = 1
        self.mouse.set_mode = lambda i: setattr(self.mouse, "active_mode", i)
        self.mouse.update = lambda: setattr(self.mouse, "active_mode", 1)
        self.assertEqual(self.apply()["status"], "failed")
        self.mouse.set_colors.assert_not_called()

    def test_exact_pixels_after_device_reorder(self):
        self.client.devices.reverse()
        self.assertEqual(self.apply(), dict(status="sent", sent=2, total=2))
        for device in self.client.devices:
            device.set_colors.assert_called_once_with(device.colors)
            self.assertNotIn(device.name, json.dumps(self.scene))

    def test_no_write_when_second_device_changes(self):
        self.keys.leds[1].name = "Different layout"
        self.assertEqual(self.apply()["status"], "stale")
        self.mouse.set_colors.assert_not_called()

    def test_missing_and_ambiguous(self):
        self.client.devices.pop()
        self.assertEqual(self.apply()["status"], "missing")
        self.client.devices.extend([self.keys, self.keys])
        self.assertEqual(self.apply()["status"], "ambiguous")
        self.mouse.set_colors.assert_not_called()

    def test_malformed_or_oversized(self):
        for data in [[], None, "{}", self.scene * 9, [None], [42], [dict(self.scene[0], cmd="x")],
                     [dict(self.scene[0], rgb="xyz")], [dict(self.scene[0], rgb="010203"*513)]]:
            with self.subTest(data=str(data)[:25]):
                result = bridge.apply_scene(self.client, json.dumps(data))
                self.assertEqual(result["status"], "invalid")
        self.assertEqual(bridge.apply_scene(self.client, "[")["status"], "invalid")
        self.assertEqual(self.apply([self.scene[0]] * 2)["status"], "ambiguous")
        self.assertEqual(self.apply([dict(self.scene[0], rgb="ffffff")])["status"], "stale")
        self.mouse.set_colors.assert_not_called()

    def test_alias_collision(self):
        self.keys.type = self.mouse.type
        self.keys.metadata.location = self.mouse.metadata.location = "/dev/hidraw0"
        self.assertEqual(self.apply([bridge.capture(d) for d in self.client.devices])["status"], "ambiguous")
        self.mouse.set_colors.assert_not_called()

    def test_bad_second_write_is_visible(self):
        self.keys.set_colors.side_effect = OSError()
        self.assertEqual(self.apply(), dict(status="partial", sent=1, total=2))

    def test_native_mode_without_manual_colour(self):
        self.mouse.modes.append(Obj(name="Cycle", color_mode=u.ModeColors.NONE))
        self.mouse.active_mode = 1
        record = bridge.capture(self.mouse)
        self.mouse.active_mode = 0
        self.mouse.set_mode = Mock(side_effect=lambda i: setattr(self.mouse, "active_mode", i))
        self.assertEqual(self.apply([record])["status"], "sent")
        self.mouse.set_mode.assert_called_once_with(1)
        self.mouse.set_colors.assert_not_called()

    def test_oversized_or_incomplete_readback_is_never_truncated(self):
        self.assertIsNone(bridge.capture(controller("Strip", 4, 513)))
        self.mouse.colors.pop()
        self.assertIsNone(bridge.capture(self.mouse))
