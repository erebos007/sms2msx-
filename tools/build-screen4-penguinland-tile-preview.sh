#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$ROOT/tools/env.sh"
cd "$ROOT"
mkdir -p build/assets
python3 - <<'PYASSET'
from pathlib import Path
import base64
asset=Path("games/PenguinLand/assets/level01_sms_cram.bin")
if not asset.exists():
    asset.write_bytes(base64.b64decode(Path(str(asset)+".b64").read_text().strip()))
PYASSET
if [ ! -s build/assets/level01_patterns_v9938_packed_90.bin ] || [ ! -s build/assets/level01_tilemap_v9938_compact.bin ]; then
  python3 - <<'PYEXTRACT'
import base64, io, zipfile
from pathlib import Path
archive = base64.b64decode(Path("games/PenguinLand/assets/Level1_V9938_runtime_assets_v1.zip.b64").read_bytes())
with zipfile.ZipFile(io.BytesIO(archive)) as z:
    for name in ("level01_patterns_v9938_packed_90.bin", "level01_tilemap_v9938_compact.bin"):
        Path("build/assets", name).write_bytes(z.read(name))
PYEXTRACT
fi
python3 tools/extract/convert_sms_cram_to_v9938.py \
  --cram games/PenguinLand/assets/level01_sms_cram.bin \
  --out-bin build/screen4-assets/level01_v9938_palette.bin \
  --out-header build/screen4-assets/level01_v9938_palette.h
python3 tools/extract/pack_level01_screen4_g3.py \
  --patterns build/assets/level01_patterns_v9938_packed_90.bin \
  --tilemap build/assets/level01_tilemap_v9938_compact.bin \
  --out-dir build/screen4-assets
"$Z88DK_HOME/bin/zcc" +msx -subtype=rom2 -create-app \
  -Ibuild/screen4-assets -o build/screen4-penguinland-tile-preview \
  tests/vdp/screen4_penguinland_tile_preview.c src/backend/msx2/vdp.c
ROM=build/screen4-penguinland-tile-preview.rom
test -s "$ROM"
SIZE=$(wc -c < "$ROM" | tr -d ' ')
[ "$SIZE" = 16384 ] || { echo "Expected 16 KiB ROM2, got $SIZE" >&2; exit 1; }
sha256sum "$ROM"
