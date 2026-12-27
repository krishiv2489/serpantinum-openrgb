"""Exercise mode and region routing without changing any physical lighting."""

import unittest
from types import SimpleNamespace as Obj
from unittest.mock import Mock

from openrgb import utils as u

import bridge


class LightingTests(unittest.TestCase):
    def setUp(self):
        self.leds = [
            Obj(name=name, set_color=Mock()) for name in ("Left", "Logo", "Right")
        ]
        self.zone = Obj(
            name="Body", leds=self.leds, set_color=Mock(), set_colors=Mock()
        )
        self.d = Obj(
            type=5,
            name="Mouse",
            metadata=Obj(serial="fixture", location="USB", vendor="Demo"),
            leds=self.leds,
            zones=[self.zone],
            set_color=Mock(),
            set_colors=Mock(),
            active_mode=0,
            modes=[
                Obj(name="Direct", color_mode=u.ModeColors.PER_LED),
                Obj(name="Cycle", color_mode=u.ModeColors.NONE),
                Obj(
                    name="Pulse",
                    color_mode=u.ModeColors.MODE_SPECIFIC,
                    colors=[1],
                    colors_max=1,
                ),
            ],
        )
        self.d.set_mode = Mock(side_effect=lambda i: setattr(self.d, "active_mode", i))
        self.client = Obj(devices=[self.d], profiles=[])
        self.info = bridge.inventory(self.client)["devices"][0]
        self.modes = [m["id"] for m in self.info["modes"]]
        self.regions = [z["id"] for z in self.info["zones"]]

    def send(self, mode="", zone="", palette=""):
        return bridge.execute(
            self.client, ["paint", self.info["id"], "ffaa01", mode, zone, palette]
        )["status"]

    def test_controller_effect(self):
        self.assertEqual(self.send(self.modes[1]), "native")
        self.d.set_mode.assert_called_once_with(1)
        self.d.set_color.assert_not_called()

    def test_pulse(self):
        self.assertEqual(self.send(self.modes[2]), "sent")
        self.d.set_color.assert_called_once_with(u.RGBColor(255, 170, 1))

    def test_zone(self):
        self.assertEqual(self.send(zone=self.regions[0]), "sent")
        self.zone.set_color.assert_called_once()
        self.d.set_color.assert_not_called()

    def test_single_led(self):
        self.assertEqual(self.send(zone=self.regions[2]), "sent")
        self.leds[1].set_color.assert_called_once()
        for other in (self.d, self.zone, self.leds[0], self.leds[2]):
            other.set_color.assert_not_called()

    def test_palette(self):
        self.assertEqual(
            self.send(zone=self.regions[0], palette="ff000000ff000000ff"), "sent"
        )
        self.zone.set_colors.assert_called_once_with(
            [u.RGBColor(255, 0, 0), u.RGBColor(0, 255, 0), u.RGBColor(0, 0, 255)]
        )

    def test_stale(self):
        self.d.modes.reverse()
        self.zone.name = "Replacement"
        self.assertEqual(self.send(self.modes[0]), "stale")
        self.assertEqual(self.send(zone=self.regions[0]), "stale")
        self.d.set_color.assert_not_called()
        self.d.set_mode.assert_not_called()

    def test_incompatible(self):
        self.assertEqual(self.send(self.modes[1], self.regions[1]), "unsupported")
        self.assertEqual(self.send(palette="bad"), "invalid")
        self.d.set_mode.assert_not_called()

    def test_group_rejected(self):
        self.info["id"] = "all"
        self.assertEqual(self.send(zone=self.regions[1]), "invalid")
