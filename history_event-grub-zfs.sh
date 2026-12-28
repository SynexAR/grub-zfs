#!/bin/sh
set -eu
PATH=/usr/sbin:/usr/bin:/sbin:/bin

[ "${ZEVENT_SUBCLASS:-}" = "history_event" ] || exit 0
case "${ZEVENT_HISTORY_INTERNAL_NAME:-}" in
    snapshot|destroy|clone|rename) ;;
    *) exit 0 ;;
esac
object="${ZEVENT_HISTORY_DSNAME:-}"
[ -n "$object" ] || exit 0
[ "$(findmnt -n -o FSTYPE / 2>/dev/null || :)" = "zfs" ] || exit 0
current_root="$(findmnt -n -o SOURCE / 2>/dev/null || :)"
[ -n "$current_root" ] || exit 0
origin="$(zfs get -H -o value origin "$current_root" 2>/dev/null || printf '%s' '-')"
case "$origin" in
    *@*) canonical_root=${origin%%@*} ;;
    *)   canonical_root=$current_root ;;
esac
# Keep the existing rule: no persistent GRUB refresh from snapshot boots.
[ "$current_root" = "$canonical_root" ] || exit 0
parent=${canonical_root%/*}
case "$object" in
    "$canonical_root"@*) ;;
    "$parent/"*)
        # A noncanonical dataset may be an eligible RW clone.  The
        # existing generator determines that; only trigger a refresh here.
        case "$object" in *@*) exit 0 ;; esac
        ;;
    *) exit 0 ;;
esac

umask 077
install -d -m 0700 /run/grub-zfs/events
mktemp /run/grub-zfs/events/event.XXXXXXXXXX >/dev/null
