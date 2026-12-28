"""Adaptive editor and multi-controller routing, without accessing hardware."""

from types import SimpleNamespace as Obj
from unittest import TestCase
from unittest.mock import Mock

from openrgb import utils as u

import bridge
import effects
from test_bridge import device
from test_effects import prepared


def controller(name, kind, count):
    d = device(name)
    d.type = kind
    d.leds = [Obj(id=i, name=f"Light {i}", set_color=Mock()) for i in range(count)]
    d.set_colors = Mock()
    d.colors = [u.RGBColor(1, 2, 3)] * count
    d.zones = []
    return d


class LayoutTests(TestCase):
    def test_types(self):
        for code, kind in [
            (0, "board"),
            (1, "ram"),
            (2, "gpu"),
            (3, "fan"),
            (4, "strip"),
            (5, "keyboard"),
            (6, "mouse"),
            (7, "mousepad"),
            (8, "headset"),
            (18, "keyboard"),
            (19, "generic"),
        ]:
            with self.subTest(code=code):
                self.assertEqual(bridge.layout_kind(Obj(name="Test", type=code)), kind)
        self.assertEqual(bridge.layout_kind(Obj(name="Case Fan 1", type=17)), "fan")

    def test_keyboard_matrix_and_multizone_led(self):
        d = controller("Keys", 5, 106)
        d.zones = [
            Obj(name="Logo", leds=d.leds[:2]),
            Obj(
                name="Keys",
                leds=d.leds[2:],
                matrix_map=[[None] + list(range(13))]
                + [[None] + list(range(i, i + 13)) for i in range(13, 104, 13)],
            ),
        ]
        data = bridge.describe(d)
        self.assertEqual(data["matrix"][0][:3], [None, 2, 3])
        self.assertEqual(data["matrix"][-1][-1], 105)
        self.assertEqual(len(data["zones"]), 108)
        self.assertEqual(data["pixels"][-1], "#010203")
        last = data["zones"][-1]["id"]
        client = Obj(devices=[d])
        args = ["paint", data["id"], "332211", "", last, ""]
        self.assertEqual(bridge.execute(client, args)["status"], "sent")
        d.leds[-1].set_color.assert_called_once_with(u.RGBColor(51, 34, 17))
        d.set_color.assert_not_called()
        d.leds[-1].name = "Replacement"
        self.assertEqual(bridge.execute(client, args)["status"], "stale")

    def test_matrix_fallback(self):
        d = controller("Keys", 5, 3)
        for grid in [
            [[0, 1, 1]],
            [[1, 2, 3]],
            [[0, 1], [2]],
            [[-1, 0, 1]],
            [[0, None, 2]],
        ]:
            d.zones = [Obj(name="Main", leds=d.leds, matrix_map=grid)]
            self.assertEqual(bridge.describe(d)["matrix"], [])

    def test_large_strip_retains_zone_control(self):
        d = controller("Strip", 4, 513)
        d.zones = [
            Obj(name="Left", leds=d.leds[:300]),
            Obj(name="Right", leds=d.leds[300:]),
        ]
        self.assertEqual(len(bridge.describe(d)["zones"]), 2)


class GroupTests(TestCase):
    def setUp(self):
        self.a = controller("Mouse", 6, 3)
        self.b = controller("RAM", 1, 8)
        self.c = controller("Other", 5, 20)
        self.client = Obj(devices=[self.c, self.b, self.a])
        self.key = "group:" + bridge.identity(self.a) + "," + bridge.identity(self.b)

    def paint(self, *extra):
        return bridge.execute(self.client, ["paint", self.key, "11bb22", *extra])

    def test_group_multistop_gradient(self):
        self.assertEqual(self.paint("gradient", "", "ff000000ff000000ff")["sent"], 2)
        self.assertEqual(self.a.set_colors.call_args.args[0][1], u.RGBColor(0, 255, 0))
        self.assertEqual(len(self.b.set_colors.call_args.args[0]), 8)
        self.assertEqual(self.paint("gradient", "", "ff0000" * 6)["status"], "invalid")
        self.c.set_colors.assert_not_called()

    def test_group_reorder_and_gradient(self):
        self.assertEqual(self.paint(), dict(status="sent", sent=2, total=2))
        self.assertEqual(self.paint("gradient", "", "ff00000000ff")["sent"], 2)
        for d in (self.a, self.b):
            d.set_color.assert_called_once()
            pixels = d.set_colors.call_args.args[0]
            self.assertEqual(len(pixels), len(d.leds))
            self.assertEqual(pixels[-1], u.RGBColor(0, 0, 255))
        self.c.set_color.assert_not_called()
        self.c.set_colors.assert_not_called()

    def test_missing_or_duplicate_member(self):
        self.client.devices.remove(self.b)
        self.assertEqual(self.paint()["status"], "missing")
        self.client.devices.extend([self.b, self.b])
        self.assertEqual(self.paint()["status"], "ambiguous")
        self.a.set_color.assert_not_called()
        with self.assertRaisesRegex(effects.Unavailable, "ambiguous"):
            effects.outputs(self.client, prepared(target=self.key))

    def test_invalid_members_and_scopes(self):
        self.assertEqual(
            self.paint("", "zone-0-0000000000000000", "")["status"], "invalid"
        )
        with self.assertRaises(ValueError):
            prepared(target=self.key, zone="led-1-0000000000000000")
        for ids in [[], ["all"], ["a" * 64] * 2, [f"{i:064x}" for i in range(17)]]:
            self.key = "group:" + ",".join(ids)
            self.assertEqual(self.paint()["status"], "invalid")
        self.a.set_color.assert_not_called()

    def test_animation_common_clock(self):
        config = prepared(target=self.key)
        channels = effects.outputs(self.client, config)
        self.assertEqual(len(channels), 2)
        for channel in channels:
            self.assertTrue(channel.draw(config, 0.32))
            self.assertFalse(channel.draw(config, 0.32))
        self.assertEqual(channels[0].last[0], channels[1].last[0])
        self.c.set_colors.assert_not_called()

    def test_incompatible_animation_no_mode_changes(self):
        self.a.active_mode = 1
        self.a.set_mode = Mock()
        self.b.modes[0].color_mode = u.ModeColors.NONE
        with self.assertRaisesRegex(effects.Unavailable, "unsupported"):
            effects.outputs(self.client, prepared(target=self.key))
        self.a.set_mode.assert_not_called()
        self.assertEqual(self.paint("", "", "ffffff000000")["status"], "unsupported")
        self.a.set_colors.assert_not_called()
