"""Exercise startup gates and ownership without accessing RGB hardware."""

import os
from pathlib import Path
import signal
import socket
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

import server


class ServerTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.folder = Path(folder.name)

    def test_name_detection(self):
        proc = self.folder / "12"
        proc.mkdir()
        self.assertFalse(server.already_running(self.folder))
        (proc / "comm").write_text("OpenRGB\n")
        self.assertTrue(server.already_running(self.folder))

    def test_live_listener_is_left_alone(self):
        with socket.socket() as listener:
            listener.bind(("127.0.0.1", 0))
            listener.listen()
            with (
                patch.object(server, "ADDRESS", listener.getsockname()),
                patch.object(server.subprocess, "run") as command,
            ):
                self.assertEqual(server.launch(), server.IN_USE)
                command.assert_not_called()
                with listener.accept()[0]:
                    pass
                self.assertTrue(server.occupied())

    def test_only_refusal_is_offline(self):
        with patch.object(socket, "create_connection", side_effect=TimeoutError):
            with self.assertRaises(TimeoutError):
                server.occupied()
        with patch.object(
            socket, "create_connection", side_effect=ConnectionRefusedError
        ):
            self.assertFalse(server.occupied())

    def test_external_app_without_server(self):
        with (
            patch.object(server, "occupied", return_value=False),
            patch.object(server, "already_running", return_value=True),
            patch.object(server.subprocess, "run") as command,
        ):
            self.assertEqual(server.launch(), server.EXISTING)
            command.assert_not_called()

    def test_missing_and_unsupported(self):
        with (
            patch.object(server, "occupied", return_value=False),
            patch.object(server, "already_running", return_value=False),
            patch.object(server.shutil, "which", return_value=None) as which,
            patch.object(server.subprocess, "run") as command,
            patch.object(server.os, "execv") as execute,
        ):
            self.assertEqual(server.launch(), server.MISSING)
            which.return_value = "/usr/bin/openrgb"
            command.return_value.stdout = b"--server --server-port --server-hostname"
            self.assertEqual(server.launch(), server.INCOMPATIBLE)
            execute.assert_not_called()

    def test_racing_listener(self):
        with (
            patch.object(server, "occupied", side_effect=[False, True]),
            patch.object(server, "already_running", return_value=False),
            patch.object(server.shutil, "which", return_value="/usr/bin/openrgb"),
            patch.object(server.subprocess, "run") as command,
            patch.object(server.os, "execv") as execute,
        ):
            command.return_value.stdout = b"--server --server-port --server-host"
            self.assertEqual(server.launch(), server.IN_USE)
            execute.assert_not_called()

    def test_foreground_pid_and_lock(self):
        # Use a test executable, a private port and real exec/termination.
        fake = self.folder / "openrgb"
        fake.write_text(f"""#!{sys.executable}
import os,signal,sys
if sys.argv[1:] == ["--help"]:
    print("--server --server-host --server-port --noautoconnect")
else:
    print(os.getpid(), *sys.argv[1:], flush=True)
    signal.pause()
""")
        fake.chmod(0o700)
        with socket.socket() as s:
            s.bind(("127.0.0.1", 0))
            port = s.getsockname()[1]
        code = f"""import server
server.ADDRESS = ('127.0.0.1',{port})
server.already_running = lambda: False
raise SystemExit(server.launch())"""
        cmd = [sys.executable, "-B", "-c", code]
        env = dict(os.environ, PATH=str(self.folder))
        with subprocess.Popen(cmd, env=env, stdout=subprocess.PIPE, text=True) as child:
            try:
                import select

                self.assertTrue(select.select([child.stdout], [], [], 5)[0])
                self.assertEqual(
                    child.stdout.readline().split(),
                    [
                        str(child.pid),
                        "--server",
                        "--server-host",
                        "127.0.0.1",
                        "--server-port",
                        str(port),
                        "--noautoconnect",
                    ],
                )
                self.assertEqual(
                    subprocess.run(cmd, env=env, timeout=5).returncode, server.IN_USE
                )
                self.assertIsNone(child.poll())
            finally:
                child.terminate()
                child.wait(timeout=5)
            self.assertEqual(child.returncode, -signal.SIGTERM)
