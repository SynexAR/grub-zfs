# grub-zfs

GRUB menu entries for ZFS snapshots and RW clones on Synex, refreshed through ZFS Event Daemon (ZED) history events.

## How it works

- `41_snapshots-zfs` is the GRUB generator that adds menu entries for snapshots and RW clones of the root dataset.
- Refreshes are driven by ZED history events, with no polling loop. The hook lives in `/usr/lib/grub-zfs/history_event-grub-zfs.sh` and is enabled by the packaged symlink `/etc/zfs/zed.d/history_event-grub-zfs.sh`.
- `grub-zfs-boot-refresh.service` runs one refresh at startup to pick up existing snapshots and RW clones after boot.

Units: `grub-zfs-zed-refresh.path`, `grub-zfs-zed-refresh.service`, `grub-zfs-boot-refresh.service`.

## Requirements

- Synex 13 / Debian 13 booting a ZFS root with GRUB
- `zfs-zed` active. The package postinst sends SIGHUP to ZED so it reloads its zedlet directory.

Installations that boot with ZFSBootMenu do not need grub-zfs.

## Build

On Debian 13 with debhelper-compat (= 13):

    ./build.sh

The package is written to the parent directory: `grub-zfs_<version>_all.deb`.

## Verify after installing

    dpkg-query -W grub-zfs zfs-zed
    systemctl is-active zfs-zed.service
    systemctl is-active grub-zfs-zed-refresh.path
    systemctl is-enabled grub-zfs-boot-refresh.service
    sudo grub-script-check /boot/grub/grub.cfg

## Upgrading from 0.1.0

Version 0.1.1 replaces the polling daemon `grub-zfsd` with ZED events, and the upgrade retires `grub-zfsd.service`. To roll back, reinstall grub-zfs 0.1.0 and enable `grub-zfsd.service`.

## License

GPL-3.0-or-later. See `LICENSE`.