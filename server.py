"""Start one foreground, loopback-only OpenRGB under Quickshell ownership."""

import fcntl
import os
from pathlib import Path
import re
import shutil
import socket
import subprocess
import sys

ADDRESS = ("127.0.0.1", 6742)
# Distinguish preflight failures from unexpected OpenRGB exits.
MISSING, IN_USE, EXISTING, INCOMPATIBLE, FAILED = range(70, 75)


def occupied():
    """Only a refused local connection is safe to treat as an unused port."""
    try:
        with socket.create_connection(ADDRESS, timeout=1):
            return True
    except ConnectionRefusedError:
        return False


def already_running(proc=Path("/proc")):
    # Check names only. Never inspect arguments or signal an existing PID.
    for entry in proc.iterdir():
        if entry.name.isdecimal():
            try:
                if (entry / "comm").read_bytes().strip().lower() == b"openrgb":
                    return True
            except OSError:
                continue
    return False


def launch():
    # Lock the installed launcher read-only. No PID files or stale locks.
    with open(__file__, "rb") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            return IN_USE
        if occupied():
            return IN_USE
        if already_running():
            return EXISTING
        binary = shutil.which("openrgb")
        if not binary or not os.path.isabs(binary):
            return MISSING
        help_text = subprocess.run(
            [binary, "--help"],
            timeout=5,
            stdin=subprocess.DEVNULL,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
        ).stdout
        flags = set(re.findall(rb"--[a-zA-Z0-9-]+", help_text))
        if not {b"--server", b"--server-host", b"--server-port"} <= flags:
            return INCOMPATIBLE
        args = [
            binary,
            "--server",
            "--server-host",
            ADDRESS[0],
            "--server-port",
            str(ADDRESS[1]),
        ]
        if b"--noautoconnect" in flags:
            args.append("--noautoconnect")
        if occupied():
            return IN_USE
        if already_running():
            return EXISTING
        os.set_inheritable(lock.fileno(), True)
        # Keep the same PID so stopping the QML Process stops exactly this server.
        os.execv(binary, args)


if __name__ == "__main__":
    try:
        sys.exit(launch())
    except (OSError, subprocess.SubprocessError):
        sys.exit(FAILED)
