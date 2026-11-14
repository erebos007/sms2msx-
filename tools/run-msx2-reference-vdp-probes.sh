#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$HERE/tools/env.sh"
cd "$HERE"

ROM_DIR=${1:-build/reference-profile}
mkdir -p build ci-logs

run_probe() {
  name=$1
  rom=$2
  script=$3
  log="build/openmsx_${name}.log"
  test -s "$rom" || { echo "Missing ROM2 diagnostic: $rom" >&2; exit 2; }
  rm -f "build/${name}_result.bin" "build/${name}_result.txt"
  timeout 40s xvfb-run -a "$OPENMSX_HOME/bin/openmsx" \
    -machine C-BIOS_MSX2_64K -cart "$rom" -script "$script" >"$log" 2>&1
  if grep -Eiq "fatal error|couldn't find ROM file|error in .*machine" "$log"; then
    cat "$log" >&2
    echo "FAIL: openMSX failed during $name." >&2
    exit 1
  fi
}

run_probe screen5 "$ROM_DIR/screen5-probe.rom" tests/vdp/capture_screen5_probe.tcl
run_probe vram_bank_isolation "$ROM_DIR/vram-bank-isolation-probe.rom" tests/vdp/capture_vram_bank_isolation.tcl

sh tools/run-penguinland-55band-runtime-probe-rom.sh \
  "$ROM_DIR/penguinland-55band-runtime-probe-real-assets.rom"
cp build/penguinland_55band_runtime_result.json \
  build/penguinland_55band_real_asset_runtime_result.json
cp build/penguinland_55band_result.bin \
  build/penguinland_55band_real_asset_result.bin

python3 - <<'PY'
from pathlib import Path
import hashlib, json
root = Path("build")
screen = (root / "screen5_probe_result.bin").read_bytes()
expected_screen = bytes((0x31, 0x42, 0x53, 0x64, 0x75, 0x86, 0x97, 0xA8))
assert len(screen) == 26, f"SCREEN 5 result length: {len(screen)}"
assert screen[0] == 0xA5 and screen[1] == 0x5A, f"SCREEN 5 status: {screen[:2].hex()}"
assert screen[2:10] == expected_screen, f"SCREEN 5 CPU readback: {screen[2:10].hex()}"
assert screen[10:18] == expected_screen, f"SCREEN 5 HMMM readback: {screen[10:18].hex()}"
assert screen[18:26] == expected_screen, f"SCREEN 5 expected bytes: {screen[18:26].hex()}"

banks = (root / "vram_bank_isolation_result.bin").read_bytes()
bank0 = bytes(range(0x10, 0x18))
bank2 = bytes(range(0x80, 0x88))
assert len(banks) == 34, f"VRAM bank result length: {len(banks)}"
assert banks[0] == 0xA5 and banks[1] == 0x5A, f"VRAM bank status: {banks[:2].hex()}"
assert banks[2:10] == bank0, f"VRAM bank 0 readback: {banks[2:10].hex()}"
assert banks[10:18] == bank2, f"VRAM bank 2 readback: {banks[10:18].hex()}"
assert banks[18:26] == bank0 and banks[26:34] == bank2, "VRAM expected signatures mismatch"

report = {
    "machine": "C-BIOS_MSX2_64K",
    "emulator": "openMSX 22.0",
    "result": "PASS",
    "hardware_profile": {"main_ram_kib": 64, "vdp": "V9938", "vram_kib": 128},
    "screen5": {
        "result": "PASS",
        "cpu_readback_hex": screen[2:10].hex(),
        "hmmm_readback_hex": screen[10:18].hex(),
        "result_block_sha256": hashlib.sha256(screen).hexdigest(),
    },
    "vram_bank_isolation": {
        "result": "PASS",
        "r8_vr": 1,
        "bank0_readback_hex": banks[2:10].hex(),
        "bank2_readback_hex": banks[10:18].hex(),
        "result_block_sha256": hashlib.sha256(banks).hexdigest(),
    },
}
(root / "msx2_reference_vdp_probes.json").write_text(json.dumps(report, indent=2) + "\n")
print(json.dumps(report, indent=2))
PY
