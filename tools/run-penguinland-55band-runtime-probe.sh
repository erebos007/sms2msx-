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
  tests/vdp/penguinland_55band_runtime_probe.c src/backend/msx2/vdp.c
rm -f build/penguinland_55band_result.bin build/penguinland_55band_result.txt
timeout 90s xvfb-run -a "$OPENMSX_HOME/bin/openmsx" \
  -machine C-BIOS_MSX2_64K \
  -cart build/penguinland-55band-runtime-probe.rom \
  -script tests/vdp/capture_penguinland_55band_probe.tcl \
  >build/openmsx_penguinland_55band_probe.log 2>&1
python3 - <<'PY'
from pathlib import Path
import hashlib, json
root=Path("build")
data=(root/"penguinland_55band_result.bin").read_bytes()
assert len(data)==10, f"unexpected result size: {len(data)}"
assert data[0]==0xA5, f"missing completion marker: {data.hex()}"
assert data[1]==0x5A, f"runtime probe status: 0x{data[1]:02X}"
commands=data[2]|(data[3]<<8)
errors=data[4]|(data[5]<<8)
assert commands==3520, f"executed {commands} HMMM commands, expected 3520"
assert errors==0, f"{errors} destination bytes differ from packed source patterns"
assert data[6]==0xFF, f"first bad band: {data[6]}"
assert data[7:9]==b"\xff\xff", f"first bad tile: {data[7:9].hex()}"
rom=(root/"penguinland-55band-runtime-probe.rom").read_bytes()
report={
 "machine":"C-BIOS_MSX2_64K","emulator":"openMSX 22.0","result":"PASS",
 "band_count":55,"commands_executed":commands,
 "destination_bytes_compared":commands*32,"mismatches":errors,
 "first_bad_band":None,"first_bad_tile":None,
 "rom_sha256":hashlib.sha256(rom).hexdigest(),
 "result_block_sha256":hashlib.sha256(data).hexdigest()
}
(root/"penguinland_55band_runtime_result.json").write_text(json.dumps(report,indent=2)+"\n")
print(json.dumps(report,indent=2))
PY
