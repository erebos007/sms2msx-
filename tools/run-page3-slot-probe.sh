#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$HERE/tools/env.sh"
cd "$HERE"
mkdir -p build/page3-slot-probe
ROM=${1:-build/page3-slot-probe/page3-slot-probe.rom}
if [ ! -s "$ROM" ]; then
  echo "Missing or empty diagnostic ROM: $ROM" >&2
  exit 2
fi
case "$ROM" in
  /*) ;;
  *) ROM="$HERE/$ROM" ;;
esac
rm -f build/page3-slot-probe/page3_slot_probe_result.bin build/page3-slot-probe/page3_slot_probe_result.txt
xvfb-run -a "$OPENMSX_HOME/bin/openmsx" -machine Sony_HB-F1 \
  -cart "$ROM" \
  -script tests/memory/capture_page3_slot_probe.tcl \
  >build/page3-slot-probe/openmsx.log 2>&1
python3 - <<'PY'
from pathlib import Path
import hashlib, json
root = Path("build/page3-slot-probe")
data = (root / "page3_slot_probe_result.bin").read_bytes()
expected = bytes((0x13,0x27,0x3B,0x4D,0x5F,0x61,0x75,0x89))
inverse = bytes((0xEC,0xD8,0xC4,0xB2,0xA0,0x9E,0x8A,0x76))
assert len(data) == 21, f"unexpected result length: {len(data)}"
assert data[0] == 0xA5, f"bad marker: {data[0]:02X}"
assert data[1] == 0x5A, f"probe status: {data[1]:02X}"
assert data[4:12] == expected, f"pattern mismatch: {data[4:12].hex()}"
assert data[12:20] == inverse, f"inverse mismatch: {data[12:20].hex()}"
assert data[20] == 0x5A, f"completion marker: {data[20]:02X}"
report = {
    "machine": "Sony_HB-F1",
    "emulator": "openMSX 22.0",
    "result": "PASS",
    "bios_rslreg_after_remap": f"0x{data[2]:02X}",
    "slttbl_primary3_shadow_fcc8": f"0x{data[3]:02X}",
    "page3_slot_expected": "primary 3, secondary 3",
    "stack_after_remap": "0xBFF0 (page 2)",
    "pattern_hex": data[4:12].hex(),
    "inverse_pattern_hex": data[12:20].hex(),
    "result_block_sha256": hashlib.sha256(data).hexdigest(),
}
(root / "page3_slot_probe_result.json").write_text(json.dumps(report, indent=2) + "\\n")
print(json.dumps(report, indent=2))
PY
