#!/usr/bin/env python3
"""Non-privileged tests for history_event-grub-zfs.sh filtering."""
from pathlib import Path
import os
import subprocess
import tempfile

SOURCE = Path(__file__).resolve().parent.parent / "history_event-grub-zfs.sh"
CANON = "zpsynex/ROOT/synex/root"


def fake_command(path, content):
    path.write_text("#!/bin/sh\n" + content)
    path.chmod(0o755)


def check(root, operation, object_name, expected):
    with tempfile.TemporaryDirectory(prefix="grub-zfs-zedlet-") as folder:
        directory = Path(folder)
        fake_bin = directory / "bin"
        fake_bin.mkdir()
        fake_command(fake_bin / "findmnt", 'case "$*" in *FSTYPE*) echo zfs ;; *SOURCE*) echo "$SIM_ROOT" ;; esac\n')
        fake_command(fake_bin / "zfs", 'case "$*" in *origin*) echo "$SIM_ORIGIN" ;; esac\n')
        events = directory / "events"
        script = directory / "zedlet"
        source = SOURCE.read_text()
        source = source.replace('PATH=/usr/sbin:/usr/bin:/sbin:/bin', f'PATH={fake_bin}:/usr/sbin:/usr/bin:/sbin:/bin')
        source = source.replace('/run/grub-zfs/events', str(events))
        script.write_text(source)
        script.chmod(0o755)
        env = os.environ.copy()
        env.update(ZEVENT_SUBCLASS="history_event", ZEVENT_HISTORY_INTERNAL_NAME=operation,
                   ZEVENT_HISTORY_DSNAME=object_name, SIM_ROOT=root,
                   SIM_ORIGIN=f"{CANON}@snap" if root != CANON else "-")
        subprocess.run([str(script)], env=env, check=True, timeout=5)
        found = list(events.glob("event.*"))
        assert bool(found) == expected, (root, operation, object_name, found)


if __name__ == "__main__":
    cases = [
        (CANON, "snapshot", CANON+"@manual", True),
        (CANON, "destroy", CANON+"@manual", True),
        (CANON, "clone", CANON+"_clone", True),
        (CANON, "rename", CANON+"_clone", True),
        (CANON, "snapshot", CANON+"_unrelated@snap", False),
        (CANON, "write", CANON+"@manual", False),
        (CANON, "snapshot", "otherpool/ROOT/root@manual", False),
        (CANON+"_clone", "snapshot", CANON+"@manual", False),
    ]
    for c in cases:
        check(*c)
    print("PASS:", len(cases), "ZED event filter cases")
