#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
if [ "$#" -lt 2 ]; then
    echo "Usage: $0 output-basename adapter.asm [assets.asm ...]" >&2
    exit 2
fi
out=$1
shift
hz=${SMS2MSX_DISPLAY_HZ:-60}
case $hz in 50|60) ;; *) echo "DISPLAY_HZ must be 50 or 60" >&2; exit 2;; esac
case ${SMS2MSX_CARTRIDGE:-ROM2} in
    ROM2) set -- -subtype=rom2 "$@" ;;
    ASCII8) set -- -subtype=rom -pragma-define:MAPPER_ASCII8 -Ca-DSMS2MSX_MEGAROM=1 "$@" ;;
    *) echo "SMS2MSX_CARTRIDGE must be ROM2 or ASCII8" >&2; exit 2 ;;
esac
"${ZCC:-zcc}" +msx -create-app -m -Ca-DSMS2MSX_DISPLAY_HZ="$hz" \
    -o "$out" "$root/src/core/main.asm" "$root/src/core/clock.asm" \
    "$root/src/core/input.asm" "$root/src/core/input_button2.asm" "$root/src/core/psg.asm" \
    "$root/src/backend/msx2/vdp.asm" "$root/src/backend/msx2/vdp_burst.asm" "$@"
