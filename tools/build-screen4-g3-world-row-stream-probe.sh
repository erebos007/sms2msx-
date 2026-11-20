#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$ROOT/tools/env.sh"
cd "$ROOT"
sh tools/build-screen4-penguinland-tile-preview.sh >/dev/null
mkdir -p build/screen4-g3-world-row-stream
"$Z88DK_HOME/bin/zcc" +msx -subtype=rom2 -create-app -Ibuild/screen4-assets \
  -o build/screen4-g3-world-row-stream/row-stream \
  tests/vdp/screen4_g3_world_row_stream_probe.c src/backend/msx2/vdp.c
ROM=build/screen4-g3-world-row-stream/row-stream.rom
[ "$(wc -c < "$ROM" | tr -d ' ')" = 16384 ] || { echo "Expected 16 KiB ROM2" >&2; exit 1; }
sha256sum "$ROM"
