#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$ROOT/tools/env.sh"
cd "$ROOT"
mkdir -p build/screen4-g3-sprite "$OPENMSX_USER_DATA/machines" "$OPENMSX_USER_DATA/systemroms" build/assets
cp tests/openmsx/machines/C-BIOS_MSX2_64K.xml "$OPENMSX_USER_DATA/machines/"
for rom in cbios_main_msx2.rom cbios_logo_msx2.rom cbios_sub.rom; do
  source_rom=$(find "$OPENMSX_HOME" -type f -name "$rom" -print -quit)
  test -n "$source_rom" || { echo "Missing C-BIOS ROM: $rom" >&2; exit 3; }
  cp "$source_rom" "$OPENMSX_USER_DATA/systemroms/$rom"
done
python3 - <<'PYASSET'
from pathlib import Path
import base64
asset=Path("games/PenguinLand/assets/level01_sms_cram.bin")
if not asset.exists():
    asset.write_bytes(base64.b64decode(Path(str(asset)+".b64").read_text().strip()))
PYASSET
if [ ! -s build/assets/level01_patterns_v9938_packed_90.bin ] || [ ! -s build/assets/level01_tilemap_v9938_compact.bin ]; then
python3 - <<'PYEXTRACT'
import base64,io,zipfile
from pathlib import Path
archive=base64.b64decode(Path("games/PenguinLand/assets/Level1_V9938_runtime_assets_v1.zip.b64").read_bytes())
with zipfile.ZipFile(io.BytesIO(archive)) as z:
    for name in ("level01_patterns_v9938_packed_90.bin","level01_tilemap_v9938_compact.bin"):
        Path("build/assets",name).write_bytes(z.read(name))
PYEXTRACT
fi
python3 tools/extract/convert_sms_cram_to_v9938.py --cram games/PenguinLand/assets/level01_sms_cram.bin --out-bin build/screen4-assets/level01_v9938_palette.bin --out-header build/screen4-assets/level01_v9938_palette.h
python3 tools/extract/pack_level01_screen4_g3.py --patterns build/assets/level01_patterns_v9938_packed_90.bin --tilemap build/assets/level01_tilemap_v9938_compact.bin --out-dir build/screen4-assets
"$Z88DK_HOME/bin/zcc" +msx -subtype=rom2 -create-app -Ibuild/screen4-assets -o build/screen4-g3-sprite/sprite-mode2 tests/vdp/screen4_g3_sprite_mode2_probe.c src/backend/msx2/vdp.c
ROM=build/screen4-g3-sprite/sprite-mode2.rom
[ "$(wc -c < "$ROM" | tr -d ' ')" = 16384 ] || { echo "Expected 16 KiB ROM2" >&2; exit 1; }
rm -f build/screen4-g3-sprite-mode2.png build/screen4-g3-sprite-mode2-result.bin
timeout 20s env SDL_AUDIODRIVER=dummy xvfb-run -a "$OPENMSX_HOME/bin/openmsx" -machine C-BIOS_MSX2_64K -cart "$ROM" -script tests/vdp/capture_screen4_g3_sprite_mode2_probe.tcl >build/screen4-g3-sprite/openmsx.log 2>&1
python3 - <<'PYVERIFY'
from pathlib import Path
r=Path("build/screen4-g3-sprite-mode2-result.bin").read_bytes()
expected=bytes((0xA5,0x5A,0,0,0,0x14))
assert r==expected,f"sprite VRAM readback mismatch: {r.hex()} != {expected.hex()}"
image=Path("build/screen4-g3-sprite-mode2.png")
assert image.is_file() and image.stat().st_size>0
print("PASS: sprite pattern/color/SAT readback; R#6=14h; screenshot captured")
PYVERIFY
sha256sum "$ROM" build/screen4-g3-sprite-mode2.png
