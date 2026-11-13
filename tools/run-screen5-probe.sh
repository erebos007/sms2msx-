#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$HERE/tools/env.sh"
cd "$HERE"
mkdir -p build
zcc +msx -subtype=rom2 -create-app -Isrc/backend/msx2 \
  -o build/v9938-screen5-coord-hmmm \
  tests/vdp/v9938_screen5_coord_hmmm_probe.c src/backend/msx2/vdp.c
rm -f build/screen5_probe_result.bin build/screen5_probe_result.txt
xvfb-run -a openmsx -machine Sony_HB-F1 \
  -cart build/v9938-screen5-coord-hmmm.rom \
  -script tests/vdp/capture_screen5_probe.tcl \
  >build/openmsx_screen5_probe.log 2>&1
python3 - <<'PY'
from pathlib import Path
import hashlib, json
root = Path("build")
data = (root / "screen5_probe_result.bin").read_bytes()
expected = bytes((0x31, 0x42, 0x53, 0x64, 0x75, 0x86, 0x97, 0xA8))
assert len(data) == 26, f"unexpected result length: {len(data)}"
assert data[0] == 0xA5, f"bad result marker: {data[0]:02X}"
assert data[1] == 0x5A, f"probe status is {data[1]:02X}, expected 5A"
assert data[2:10] == expected, f"CPU readback mismatch: {data[2:10].hex()}"
assert data[10:18] == expected, f"HMMM readback mismatch: {data[10:18].hex()}"
assert data[18:26] == expected, f"expected signature block mismatch: {data[18:26].hex()}"
rom = (root / "v9938-screen5-coord-hmmm.rom").read_bytes()
report = {
    "machine": "Sony_HB-F1",
    "emulator": "openMSX 21.0",
    "result": "PASS",
    "test_coordinates_x_dots": [0, 2, 4, 6, 8, 10, 240, 248],
    "source_y": 256,
    "destination_y": 32,
    "hmmm_nx_dots": 2,
    "hmmm_ny": 1,
    "cpu_readback_hex": data[2:10].hex(),
    "hmmm_readback_hex": data[10:18].hex(),
    "rom_sha256": hashlib.sha256(rom).hexdigest(),
    "result_block_sha256": hashlib.sha256(data).hexdigest(),
}
(root / "screen5_probe_result.json").write_text(json.dumps(report, indent=2) + "\n")
print("PASS: SCREEN 5 CPU byte addressing and 8 minimal HMMM copies.")
print("CPU:", data[2:10].hex(" "))
print("HMMM:", data[10:18].hex(" "))
PY
