"""Real SDK client against a local protocol fixture, plus deterministic frames."""

import json
import os
import socketserver
import threading
import time
import unittest
from unittest.mock import Mock
from types import SimpleNamespace as Obj

from openrgb import OpenRGBClient, utils as u
import bridge
import effects
from test_bridge import Fixture


def config(**changes):
    args = dict(
        target="a" * 64,
        zone="",
        kind="wave",
        speed=70,
        colours="ff000000ff000000ff",
        preview=False,
    )
    args.update(changes)
    return json.dumps(args)


def prepared(**changes):
    return effects.parse_config(config(**changes))


class FrameTests(unittest.TestCase):
    def test_invalid_effect_data(self):
        for invalid in (
            {"kind": "rainbow"},
            {"target": "all"},
            {"speed": 0},
            {"speed": 101},
            {"speed": True},
            {"zone": "invalid"},
            {"colours": "#abc"},
            {"colours": "123456" * 17},
        ):
            with self.subTest(invalid=invalid), self.assertRaises(ValueError):
                prepared(**invalid)

    def test_gradient_endpoints(self):
        red, blue = u.RGBColor(255, 0, 0), u.RGBColor(0, 0, 255)
        self.assertEqual(
            bridge.gradient_colors(red, blue, 3), [red, u.RGBColor(128, 0, 128), blue]
        )
        self.assertEqual(bridge.gradient_colors(red, blue, 1), [red])
        self.assertEqual(bridge.scoped(None, red, "gradient", "", [red]), "invalid")

    def test_colour_fade(self):
        c = prepared(kind="fade")
        for t, rgb in [
            (0, (255, 0, 0)),
            (0.25, (0, 255, 0)),
            (0.5, (0, 0, 255)),
            (1, (255, 0, 0)),
        ]:
            self.assertEqual(effects.frame(c, t, 4), [rgb] * 4)
        self.assertEqual(effects.frame(c, 0.15, 1), effects.frame(c, 0.85, 1))
        for colours in ("ffffff", "123456" * 6):
            with self.assertRaises(ValueError):
                prepared(kind="fade", colours=colours)

    def test_constant_palette_sleeps_only_for_uniform_output(self):
        for kind in ("fade", "wave", "spectrum"):
            self.assertTrue(prepared(kind=kind, colours="112233112233")["constant"])
            self.assertFalse(prepared(kind=kind)["constant"])
        for kind in ("comet", "sparkle", "ripple", "breathe"):
            self.assertFalse(prepared(kind=kind, colours="ff0000")["constant"])
            self.assertTrue(prepared(kind=kind, colours="000000")["constant"])

    def test_spatial_loops(self):
        for kind in ["comet", "ripple", "sparkle"]:
            with self.subTest(kind=kind):
                c = prepared(kind=kind, colours="ff8080")
                a = effects.frame(c, 0, 7)
                self.assertEqual(a, effects.frame(c, 1, 7))
                self.assertGreater(len(set(a)), 1)
                self.assertNotEqual(a, effects.frame(c, 0.2, 7))
                for phase in (0.0, 0.13, 0.57, 0.91):
                    for pixel in effects.frame(c, phase, 96):
                        self.assertTrue(
                            all(
                                0 <= channel <= maximum
                                for channel, maximum in zip(pixel, (255, 128, 128), strict=True)
                            )
                        )

    def test_comet_and_ripple_direction(self):
        for kind in ("comet", "ripple"):
            c = prepared(kind=kind, colours="ff0000")

            def brightest(phase, c=c):
                levels = effects.frame(c, phase, 8)
                return max(range(8), key=levels.__getitem__)

            if kind == "comet":
                self.assertEqual([brightest(t / 8) for t in range(8)], list(range(8)))
            else:
                self.assertIn(brightest(0), [3, 4])
                self.assertIn(brightest(0.5), [0, 7])

    def test_multistop_gradient(self):
        r, g, b = u.RGBColor(255, 0, 0), u.RGBColor(0, 255, 0), u.RGBColor(0, 0, 255)
        self.assertEqual(
            bridge.ramp_colors([r, g, b], 5),
            [r, u.RGBColor(128, 128, 0), g, u.RGBColor(0, 128, 128), b],
        )
        self.assertEqual(bridge.ramp_colors([r, g, b, g, r], 2), [r, r])
        self.assertEqual(bridge.scoped(None, r, "gradient", "", [r] * 6), "invalid")

    def test_wave(self):
        c = prepared()
        self.assertEqual(effects.frame(c, 0, 3), effects.frame(c, 1, 3))
        self.assertEqual(len(set(effects.frame(c, 0, 3))), 3)
        self.assertNotEqual(effects.frame(c, 0, 3), effects.frame(c, 0.25, 3))

    def test_spectrum(self):
        c = prepared(kind="spectrum")
        self.assertEqual(effects.frame(c, 1 / 6, 3), [(128, 128, 0)] * 3)
        self.assertEqual(effects.frame(c, 1, 3), [(255, 0, 0)] * 3)

    def test_breathe_and_duplicate_suppression(self):
        c = prepared(kind="breathe")
        d = Mock(leds=[1, 2, 3])
        output = effects.Output(d)
        self.assertTrue(output.draw(c, 0))
        self.assertEqual(output.last, [(255, 0, 0)] * 3)
        self.assertFalse(output.draw(c, 1))
        self.assertTrue(output.draw(c, 0.5))
        self.assertEqual(output.last, [(20, 0, 0)] * 3)
        self.assertEqual(d.set_colors.call_count, 2)
        self.assertTrue(d.set_colors.call_args.kwargs["fast"])

    def test_group_mouse_selection(self):
        def mouse(name, path):
            return Obj(
                name=name,
                type=u.DeviceType.MOUSE,
                metadata=Obj(location=path, vendor="Vendor", serial=""),
            )

        m1 = mouse("G102", "/dev/hidraw1")
        m2 = mouse("G203", "/dev/hidraw1")
        other = mouse("Other", "/dev/hidraw2")
        self.assertEqual(
            list(bridge.group_devices([m1, m1, m2, other], "")), [m1, other]
        )
        self.assertEqual(
            list(bridge.group_devices([m1, m2, other], bridge.identity(m2))), [m2]
        )
        self.assertEqual(
            bridge.execute(
                Obj(devices=[m1]), ["paint", "all", "abcabc", bridge.identity(m2)]
            ),
            {"status": "missing"},
        )

    def test_no_animation_for_unknown_or_ambiguous_target(self):
        mouse = Obj(
            name="Mouse",
            type=6,
            metadata=Obj(location="USB", vendor="test", serial=""),
            leds=[1],
            modes=[Obj(name="Static", color_mode=u.ModeColors.PER_LED)],
        )
        c = prepared(target=bridge.identity(mouse))
        for devices, problem in (
            ([], "missing"),
            ([mouse], "unsupported"),
            ([mouse, mouse], "ambiguous"),
        ):
            with self.assertRaisesRegex(effects.Unavailable, problem):
                effects.resolve(Obj(devices=devices), c)


class TestServer(socketserver.ThreadingTCPServer):
    daemon_threads = True

    def get_request(self):
        conn, addr = super().get_request()
        self.connections.append(conn)
        return conn, addr


class SessionTests(unittest.TestCase):
    def setUp(self):
        mode = u.ModeData(
            0,
            "Direct",
            0,
            u.ModeFlags.HAS_PER_LED_COLOR,
            None,
            None,
            None,
            None,
            None,
            None,
            None,
            None,
            None,
            u.ModeColors.PER_LED,
            None,
        )
        data = u.ControllerData(
            "Mouse",
            u.MetaData("Maker", "Test", "1", "s", "usb"),
            u.DeviceType.MOUSE,
            [u.LEDData(str(i), i) for i in range(3)],
            [u.ZoneData("Shell", u.ZoneType.LINEAR, 3, 3, 3, 0, 0)],
            [mode],
            [u.RGBColor(0, 0, 0)] * 3,
            0,
        )
        self.target = bridge.identity(
            Obj(name="Mouse", metadata=data.metadata, type=u.DeviceType.MOUSE)
        )
        self.server = TestServer(("127.0.0.1", 0), Fixture)
        self.data = data
        self.server.controller = data.pack(3)
        self.server.writes = []
        self.server.connections = []
        threading.Thread(
            target=self.server.serve_forever, args=(0.05,), daemon=True
        ).start()
        self.reader, self.writer = os.pipe()
        self.reader = os.fdopen(self.reader, "rb", buffering=0)
        self.events = []
        self.samples = []
        self.thread = threading.Thread(
            target=effects.run,
            args=(
                self.reader,
                lambda: OpenRGBClient(*self.server.server_address, protocol_version=3),
                self.events.append,
                self.samples.append,
            ),
            daemon=True,
        )
        self.thread.start()

    def tearDown(self):
        os.close(self.writer)
        self.thread.join(3)
        self.reader.close()
        self.server.shutdown()
        self.server.server_close()
        self.assertFalse(self.thread.is_alive())

    def send(self, **changes):
        os.write(self.writer, (config(target=self.target, **changes) + "\n").encode())

    def frames(self):
        return [packet for kind, packet in self.server.writes if kind == 1050]

    def until(self, condition):
        end = time.monotonic() + 4
        while not condition() and time.monotonic() < end:
            time.sleep(0.02)
        self.assertTrue(condition(), self.events)

    def test_group_frames_share_connection_and_skip_unselected_device(self):
        self.data.name = "Unselected"
        middle = self.data.pack(3)
        self.data.name = "Second"
        second = bridge.identity(
            Obj(
                name=self.data.name,
                metadata=self.data.metadata,
                type=u.DeviceType.MOUSE,
            )
        )
        self.server.controllers = [self.server.controller, middle, self.data.pack(3)]
        self.server.frames = []
        self.target = "group:" + self.target + "," + second
        self.send(kind="spectrum")
        self.until(lambda: len(self.server.frames) >= 8)
        self.assertEqual(len(self.server.connections), 1)
        for i in range(0, 8, 2):
            a, b = self.server.frames[i : i + 2]
            self.assertEqual((a[0], b[0]), (0, 2))
            self.assertEqual(a[1], b[1])

    def test_reuse_and_reconnect(self):
        self.send()
        self.until(lambda: len(self.frames()) >= 5)
        self.assertEqual(self.samples, [])
        self.send(kind="spectrum", speed=98, preview=True)
        self.until(lambda: len(self.frames()) >= 10 and len(self.samples) > 0)
        self.assertEqual(len(self.server.connections), 1)
        self.assertEqual(self.events, ["streaming"])
        self.server.connections[0].shutdown(2)
        self.until(lambda: self.events.count("streaming") >= 2)
        self.assertEqual(len(self.server.connections), 2)
        self.assertIn("reconnecting", self.events)

    def test_large_preview_and_constant_preview_reenable(self):
        self.data.leds = [u.LEDData(str(i), i) for i in range(48)]
        self.data.colors = [u.RGBColor(0, 0, 0)] * 48
        self.data.zones = [u.ZoneData("Strip", u.ZoneType.LINEAR, 48, 48, 48, 0, 0)]
        self.server.controller = self.data.pack(3)
        self.send(kind="wave", colours="000000", preview=False)
        self.until(lambda: len(self.frames()) == 1)
        self.send(kind="wave", colours="000000", preview=True)
        self.until(lambda: len(self.samples) == 1)
        self.assertEqual(self.samples[0], ["#000000"] * 48)
        self.assertEqual(len(self.frames()), 1)

    def test_black_sleeps_until_input(self):
        self.send(kind="breathe", colours="000000")
        self.until(lambda: len(self.frames()) == 1)
        time.sleep(0.25)
        self.assertEqual(len(self.frames()), 1)
        self.send(kind="breathe", colours="88aacc")
        self.until(lambda: len(self.frames()) > 1)

    def test_new_effects_use_one_session(self):
        for kind in ("comet", "ripple", "sparkle", "fade"):
            before = len(self.frames())
            self.send(kind=kind)
            self.until(lambda before=before: len(self.frames()) >= before + 3)
        self.assertEqual(len(self.server.connections), 1)
        self.assertEqual(self.events, ["streaming"])

    def test_individual_led(self):
        self.send(zone=bridge.key("led", 1, "1", 3))
        self.until(lambda: len([p for k, p in self.server.writes if k == 1052]) >= 3)
        self.assertFalse(self.frames())
        self.assertTrue(
            all(
                int.from_bytes(p[:4], "little") == 1
                for k, p in self.server.writes
                if k == 1052
            )
        )
