#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$HERE/tools/env.sh"
cd "$HERE"

ROM=${1:-build/toolchain-smoke/generic-page3-ram-probe.rom}
MACHINE=${2:-C-BIOS_MSX2_64K}
export SMS2MSX_MACHINE="$MACHINE"
LOG="$HERE/build/openmsx_generic_page3_ram_probe.log"
mkdir -p "$HERE/build"
test -s "$ROM" || { echo "Missing generic page-3 RAM probe ROM: $ROM" >&2; exit 2; }
case "$ROM" in
  /*) ;;
  *) ROM="$HERE/$ROM" ;;
esac
rm -f build/generic_page3_ram_probe_result.bin build/generic_page3_ram_probe_result.txt

timeout 40s xvfb-run -a "$OPENMSX_HOME/bin/openmsx" \
  -machine "$MACHINE" -cart "$ROM" \
  -script tests/memory/capture_generic_page3_ram_probe.tcl >"$LOG" 2>&1

python3 - <<'PY'
from pathlib import Path
import hashlib, json, os

data = Path("build/generic_page3_ram_probe_result.bin").read_bytes()
pattern = bytes((0x13,0x27,0x3B,0x4D,0x5F,0x61,0x75,0x89))
inverse = bytes((0xEC,0xD8,0xC4,0xB2,0xA0,0x9E,0x8A,0x76))
assert len(data) == 24, f"unexpected result length: {len(data)}"
assert data[0] == 0xA5, f"bad marker: {data[0]:02X}"
assert data[1] == 0x5A, f"page-3 RAM test status: {data[1]:02X}"
assert data[6:14] == pattern, f"pattern mismatch: {data[6:14].hex()}"
assert data[14:22] == inverse, f"inverse mismatch: {data[14:22].hex()}"
assert data[23] == 0x5A, f"completion marker: {data[23]:02X}"

rslreg, exptbl, slttbl, candidate = data[2:6]
page3_primary = (rslreg >> 6) & 3
page2_primary = (rslreg >> 4) & 3
if exptbl & 0x80:
    page3_secondary = (slttbl >> 6) & 3
    page2_secondary = (slttbl >> 4) & 3
    page3_slot = 0x80 | (page3_secondary << 2) | page3_primary
    page2_slot = 0x80 | (page2_secondary << 2) | page2_primary
else:
    page3_slot = page3_primary
    page2_slot = page2_primary
assert page3_slot == candidate, f"page 3 slot mismatch: actual={page3_slot:02X} expected={candidate:02X}"
assert page2_slot == candidate, f"page 2 was not mapped to detected RAM: actual={page2_slot:02X} expected={candidate:02X}"

report = {
    "machine": os.environ["SMS2MSX_MACHINE"],
    "emulator": "openMSX 22.0",
    "result": "PASS",
    "rslreg_after_mapping": f"0x{rslreg:02X}",
    "exptbl_detected_primary": f"0x{exptbl:02X}",
    "slttbl_detected_primary": f"0x{slttbl:02X}",
    "detected_page3_ram_slot": f"0x{candidate:02X}",
    "page3_slot_after_mapping": f"0x{page3_slot:02X}",
    "page2_slot_before_mapping": f"0x{data[22]:02X}",
    "page2_slot_after_mapping": f"0x{page2_slot:02X}",
    "page2_remap_required": data[22] != candidate,
    "pattern_hex": data[6:14].hex(),
    "inverse_pattern_hex": data[14:22].hex(),
    "result_block_sha256": hashlib.sha256(data).hexdigest(),
}
Path("build/generic_page3_ram_probe_result.json").write_text(json.dumps(report, indent=2) + "\n")
print(json.dumps(report, indent=2))
PY
