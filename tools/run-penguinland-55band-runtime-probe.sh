#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$HERE/tools/env.sh"
cd "$HERE"
ASSET_ZIP=$(printenv SMS2MSX_PENGUINLAND_ASSETS || true)
if [ -z "$ASSET_ZIP" ] || [ ! -f "$ASSET_ZIP" ]; then
  echo "Set SMS2MSX_PENGUINLAND_ASSETS to the Level1_V9938_runtime_assets_v1.zip path." >&2
  exit 2
fi
mkdir -p build/generated
python3 tools/generate-penguinland-55band-probe-assets.py "$ASSET_ZIP"
zcc +msx -subtype=rom2 -create-app -Ibuild/generated -Isrc/backend/msx2 \
  -o build/penguinland-55band-runtime-probe \
  tests/vdp/penguinland_55band_runtime_probe.c games/PenguinLand/runtime/level01_stream.c src/backend/msx2/vdp.c
sh tools/run-penguinland-55band-runtime-probe-rom.sh \
  build/penguinland-55band-runtime-probe.rom
