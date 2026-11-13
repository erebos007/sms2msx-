#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$HERE/tools/env.sh"
cd "$HERE"
mkdir -p build
zcc +msx -subtype=rom2 -create-app -Isrc/backend/msx2 \
  -o build/v9938-vram-bank-isolation \
  tests/vdp/v9938_vram_bank_isolation_probe.c src/backend/msx2/vdp.c
rm -f build/vram_bank_isolation_result.bin build/vram_bank_isolation_result.txt
xvfb-run -a openmsx -machine Sony_HB-F1 \
  -cart build/v9938-vram-bank-isolation.rom \
  -script tests/vdp/capture_vram_bank_isolation.tcl \
  >build/openmsx_vram_bank_isolation.log 2>&1
python3 - <<'PY'
from pathlib import Path
import hashlib, json
root = Path("build")
data = (root / "vram_bank_isolation_result.bin").read_bytes()
bank0 = bytes(range(0x10, 0x18))
bank2 = bytes(range(0x80, 0x88))
assert len(data) == 34, f"unexpected result length: {len(data)}"
assert data[0] == 0xA5, f"bad result marker: {data[0]:02X}"
assert data[1] == 0x5A, f"probe status is {data[1]:02X}, expected 5A"
assert data[2:10] == bank0, f"bank0 mismatch: {data[2:10].hex()}"
assert data[10:18] == bank2, f"bank2 mismatch: {data[10:18].hex()}"
assert data[18:26] == bank0, f"bank0 expected block mismatch: {data[18:26].hex()}"
assert data[26:34] == bank2, f"bank2 expected block mismatch: {data[26:34].hex()}"
rom = (root / "v9938-vram-bank-isolation.rom").read_bytes()
report = {
    "machine": "Sony_HB-F1",
    "emulator": "openMSX 21.0",
    "result": "PASS",
    "r8_vr": "1",
    "r8_value": "08h",
    "bank0_address": "0x0100",
    "bank2_address": "0x8100",
    "bank0_readback_hex": data[2:10].hex(),
    "bank2_readback_hex": data[10:18].hex(),
    "rom_sha256": hashlib.sha256(rom).hexdigest(),
    "result_block_sha256": hashlib.sha256(data).hexdigest(),
}
(root / "vram_bank_isolation_result.json").write_text(json.dumps(report, indent=2) + "\n")
print("PASS: C backend independently accesses VDP VRAM banks 0 and 2.")
print("Bank 0:", data[2:10].hex(" "))
print("Bank 2:", data[10:18].hex(" "))
PY
