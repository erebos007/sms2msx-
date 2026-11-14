#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$HERE/tools/env.sh"
cd "$HERE"
mkdir -p build/penguinland-probe-smoke build/generated
python3 - <<'PY'
from pathlib import Path
import zipfile
p=Path("build/penguinland-probe-smoke/synthetic-assets.zip")
with zipfile.ZipFile(p,"w",compression=zipfile.ZIP_STORED) as z:
    z.writestr("level01_patterns_v9938_packed_90.bin",bytes(90*32))
    z.writestr("level01_tilemap_v9938_compact.bin",bytes(32*110*2))
PY
python3 tools/generate-penguinland-55band-probe-assets.py \
  build/penguinland-probe-smoke/synthetic-assets.zip
python3 tools/test-penguinland-55band-assets.py \
  build/penguinland-probe-smoke/synthetic-assets.zip \
  --report build/penguinland-probe-smoke/host-model.json
zcc +msx -subtype=rom2 -create-app -Ibuild/generated -Isrc/backend/msx2 \
  -o build/penguinland-probe-smoke/runtime-probe \
  tests/vdp/penguinland_55band_runtime_probe.c src/backend/msx2/vdp.c
test -s build/penguinland-probe-smoke/runtime-probe.rom
size=$(wc -c < build/penguinland-probe-smoke/runtime-probe.rom)
test "$size" -eq 16384
echo "PASS: Penguin Land 55-band runtime diagnostic compiles to a 16 KiB ROM2."
