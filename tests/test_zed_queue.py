#!/usr/bin/env python3
"""Regression tests for the queue handling in grub-zfs-zed-refresh.

Tests use a temporary directory and a stubbed refresh executable; they
never run ZFS, GRUB, systemd, or privileged operations.
"""
import os
from pathlib import Path
import subprocess
import tempfile
import time

SRC = Path(__file__).resolve().parent.parent / "grub-zfs-zed-refresh"


def setup(tmp, mock):
    event_dir = tmp / "events"
    event_dir.mkdir()
    script = tmp / "runner"
    source = SRC.read_text()
    source = source.replace("CONFIG=/etc/default/grub-zfs/config", "CONFIG=/nonexistent-grub-zfs-test-config")
    source = source.replace('DELAY="${GRUB_ZFS_EVENT_REFRESH_DELAY:-${GRUB_ZFS_DAEMON_REFRESH_DELAY:-5}}"', "DELAY=1")
    source = source.replace("EVENT_DIR=/run/grub-zfs/events", f"EVENT_DIR={event_dir}")
    source = source.replace("/usr/lib/grub-zfs/grub-zfs-refresh-canonical", str(mock))
    script.write_text(source)
    script.chmod(0o755)
    return script, event_dir


def run_burst(tmp):
    marker = tmp / "refreshes"
    mock = tmp / "mock"
    mock.write_text(f"#!/bin/sh\necho refresh >> {marker}\n")
    mock.chmod(0o755)
    script, event_dir = setup(tmp, mock)
    for i in range(6):
        (event_dir / f"event.{i}").touch()
    subprocess.run([str(script)], check=True, timeout=8)
    assert marker.read_text().splitlines() == ["refresh"]
    assert not list(event_dir.iterdir())


def run_arrival_during_refresh(tmp):
    marker = tmp / "refreshes"
    running = tmp / "running"
    mock = tmp / "mock"
    mock.write_text(f"#!/bin/sh\necho refresh >> {marker}\ntouch {running}\nsleep 1\n")
    mock.chmod(0o755)
    script, event_dir = setup(tmp, mock)
    (event_dir / "event.1").touch()
    proc = subprocess.Popen([str(script)], stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    try:
        for _ in range(100):
            if running.exists():
                break
            time.sleep(.03)
        assert running.exists(), "mock refresh did not start"
        (event_dir / "event.2").touch()
        stdout, stderr = proc.communicate(timeout=10)
        assert proc.returncode == 0, (stdout, stderr)
        assert len(marker.read_text().splitlines()) == 2
        assert not list(event_dir.iterdir())
    finally:
        if proc.poll() is None:
            proc.kill()
            proc.wait()


def run_failed_refresh_keeps_pending(tmp):
    mock = tmp / "mock"
    mock.write_text("#!/bin/sh\nexit 1\n")
    mock.chmod(0o755)
    script, event_dir = setup(tmp, mock)
    (event_dir / "event.1").touch()
    proc = subprocess.run([str(script)], capture_output=True, text=True, timeout=8)
    assert proc.returncode != 0
    assert (event_dir / "event.1").exists(), "failure dropped pending event"


if __name__ == "__main__":
    for scenario in (run_burst, run_arrival_during_refresh, run_failed_refresh_keeps_pending):
        with tempfile.TemporaryDirectory(prefix="grub-zfs-zed-queue-") as temp:
            scenario(Path(temp))
            print("PASS:", scenario.__name__)
