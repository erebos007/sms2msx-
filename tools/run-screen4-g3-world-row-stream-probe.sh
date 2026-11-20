#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$ROOT/tools/env.sh"
cd "$ROOT"
sh tools/build-screen4-g3-world-row-stream-probe.sh
mkdir -p "$OPENMSX_USER_DATA/machines" "$OPENMSX_USER_DATA/systemroms"
cp tests/openmsx/machines/C-BIOS_MSX2_64K.xml "$OPENMSX_USER_DATA/machines/"
for rom in cbios_main_msx2.rom cbios_logo_msx2.rom cbios_sub.rom; do
  source_rom=$(find "$OPENMSX_HOME" -type f -name "$rom" -print -quit)
  test -n "$source_rom" || { echo "Missing C-BIOS ROM: $rom" >&2; exit 3; }
  cp "$source_rom" "$OPENMSX_USER_DATA/systemroms/$rom"
done
rm -f build/screen4-g3-world-row-stream-result.bin build/screen4-g3-world-row-stream.png
timeout 35s env SDL_AUDIODRIVER=dummy xvfb-run -a \
  "$OPENMSX_HOME/bin/openmsx" -machine C-BIOS_MSX2_64K \
  -cart build/screen4-g3-world-row-stream/row-stream.rom \
  -script tests/vdp/capture_screen4_g3_world_row_stream_probe.tcl \
  >build/screen4-g3-world-row-stream/openmsx.log 2>&1
python3 - <<'PYVERIFY'
from pathlib import Path
result=Path("build/screen4-g3-world-row-stream-result.bin").read_bytes()
expected=bytes((0xA5,0x5A,0,0,86,176,0xFF,0xFF,0,0,0,120,39))
assert result==expected, f"world row streamer result {result.hex()} != {expected.hex()}"
image=Path("build/screen4-g3-world-row-stream.png")
assert image.is_file() and image.stat().st_size>0
print("PASS: 688 per-frame R#23 updates, 86 streamed rows, final PNT ring and world-space actor readback exact")
PYVERIFY
sha256sum build/screen4-g3-world-row-stream/row-stream.rom build/screen4-g3-world-row-stream.png
