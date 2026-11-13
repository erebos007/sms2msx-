#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$HERE/tools/env.sh"
cd "$HERE"
mkdir -p build
zcc +msx -subtype=rom2 -create-app -o build/msx2-mapper-probe tests/memory/msx2_mapper_probe.c
rm -f build/mapper_probe_result.bin build/mapper_probe_result.txt
xvfb-run -a openmsx -machine Philips_NMS_8250 \
  -cart build/msx2-mapper-probe.rom \
  -script tests/memory/capture_mapper_probe.tcl \
  >build/openmsx_mapper_probe.log 2>&1
python3 - <<'PY'
from pathlib import Path
import hashlib, json
root = Path("build")
data = (root / "mapper_probe_result.bin").read_bytes()
assert len(data) == 17, f"unexpected result length: {len(data)}"
assert data[0] == 0xA5, f"bad result marker: {data[0]:02X}"
assert data[16] == 0x5A, f"bad completion marker: {data[16]:02X}"
report = {
    "machine": "Philips_NMS_8250",
    "emulator": "openMSX",
    "result": "PASS" if data[1] == 0x5A else "FAIL",
    "status": f"0x{data[1]:02X}",
    "primary_slot_register": f"0x{data[2]:02X}",
    "page2_primary_slot": data[2] >> 4 & 3,
    "page2_slot_expanded": bool(data[3]),
    "page2_secondary_slot_register": f"0x{data[4]:02X}",
    "page2_slot_id": f"0x{data[5]:02X}",
    "page3_slot_id": f"0x{data[6]:02X}",
    "segment_readback": [f"0x{x:02X}" for x in data[7:15]],
    "distinct_segments_observed": data[15],
    "tested_segments": 8,
    "tested_address": "0x8000",
    "mapper_register": "0xFE (page 2)",
    "result_block_sha256": hashlib.sha256(data).hexdigest(),
}
(root / "mapper_probe_result.json").write_text(json.dumps(report, indent=2) + "\n")
print(json.dumps(report, indent=2))
if data[1] != 0x5A:
    raise SystemExit("Mapper probe did not observe eight independent segments.")
PY
