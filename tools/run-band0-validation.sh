#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$HERE/tools/env.sh"
cd "$HERE"
mkdir -p build/band0-validation
python3 tools/build-band0-validation.py > build/band0-validation/build.log
rm -f build/band0-validation/capture.txt build/band0-validation/band0_actual_page0.bin
xvfb-run -a openmsx -machine Sony_HB-F1 \
  -cart build/band0-validation/PenguinLand_band0_R8VR1_readback.rom \
  -script tests/vdp/capture_band0_validation.tcl \
  >build/band0-validation/openmsx.log 2>&1
python3 - <<'PY'
from pathlib import Path
import hashlib, json
root = Path("build/band0-validation")
meta = json.loads((root / "build_metadata.json").read_text())
actual = (root / "band0_actual_page0.bin").read_bytes()
expected = (root / "band0_expected_page0.bin").read_bytes()
capture = (root / "capture.txt").read_text().splitlines()
assert len(actual) == len(expected) == 2048, f"bad page0 size: actual={len(actual)}, expected={len(expected)}"
assert capture[0] == "markers=0a0000", f"ROM completion marker missing: {capture[0]}"
assert capture[1] == "page0_ram_size=2048", capture[1]
regs_hex = capture[2].split("=", 1)[1]
regs = bytes.fromhex(regs_hex)
assert regs[8] == 0x08, f"R#8.VR not set: R#8={regs[8]:02X}h"
mismatches = [(i, e, a) for i, (e, a) in enumerate(zip(expected, actual)) if e != a]
report = {
    **meta,
    "result": "PASS" if not mismatches else "FAIL",
    "actual_page0_sha256": hashlib.sha256(actual).hexdigest(),
    "mismatches": len(mismatches),
    "mismatch_examples": mismatches[:20],
    "vdp_r8": f"{regs[8]:02X}h",
    "runtime_markers": capture[0].split("=", 1)[1],
}
(root / "band0_validation_result.json").write_text(json.dumps(report, indent=2) + "\n")
if mismatches:
    raise SystemExit(f"FAIL: {len(mismatches)} mismatches; see {root/'band0_validation_result.json'}")
print("PASS: all 64 HMMM commands match the independent SCREEN 5 reference.")
print("Bytes compared:", len(actual))
print("SHA-256:", report["actual_page0_sha256"])
print("R#8:", report["vdp_r8"])
PY
