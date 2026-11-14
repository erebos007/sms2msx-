#!/bin/sh
set -eu
if [ "$#" -ne 1 ]; then
  echo "usage: run-penguinland-55band-runtime-probe-rom.sh ROM" >&2
  exit 2
fi
HERE=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$HERE/tools/env.sh"
cd "$HERE"
ROM=$(realpath "$1")
test -s "$ROM" || { echo "Missing runtime probe ROM: $ROM" >&2; exit 2; }
mkdir -p build
rm -f build/penguinland_55band_result.bin build/penguinland_55band_result.txt
timeout 150s xvfb-run -a "$OPENMSX_HOME/bin/openmsx" \
  -machine C-BIOS_MSX2_64K -cart "$ROM" \
  -script tests/vdp/capture_penguinland_55band_probe.tcl \
  >build/openmsx_penguinland_55band_probe.log 2>&1
ROM_PATH="$ROM" python3 - <<'PY'
from pathlib import Path
import hashlib, json, os
root=Path("build")
data=(root/"penguinland_55band_result.bin").read_bytes()
assert len(data)==14, f"unexpected result size: {len(data)}"
assert data[0]==0xA5, f"missing completion marker: {data.hex()}"
assert data[1]==0x5A, f"runtime probe status: 0x{data[1]:02X}"
commands=data[2]|(data[3]<<8)
errors=data[4]|(data[5]<<8)
assert commands==3520, f"executed {commands} HMMM commands, expected 3520"
assert errors==0, f"{errors} destination bytes differ from packed source patterns"
assert data[6]==0xFF, f"first bad band: {data[6]}"
assert data[7:9]==b"\xff\xff", f"first bad tile: {data[7:9].hex()}"
frames=data[10]|(data[11]<<8)
max_per_frame=data[12]
assert data[9]==16, f"initial preload bands: {data[9]}, expected 16"
assert frames==880, f"frame count: {frames}, expected 880 at 4 commands/frame"
assert max_per_frame==4, f"maximum commands in a frame: {max_per_frame}, expected 4"
overruns=data[13]
assert overruns==0, f"VBlank overruns detected: {overruns}"
rom=Path(os.environ["ROM_PATH"])
report={
 "machine":"C-BIOS_MSX2_64K","emulator":"openMSX 22.0","result":"PASS",
 "band_count":55,"commands_executed":commands,
 "destination_bytes_compared":commands*32,"mismatches":errors,
 "initial_preload_bands":data[9],"scheduler_pump_calls":frames,
 "max_commands_per_frame":max_per_frame,"command_budget_per_frame":4,
 "missed_vblanks":overruns,
 "first_bad_band":None,"first_bad_tile":None,
 "rom_sha256":hashlib.sha256(rom.read_bytes()).hexdigest(),
 "result_block_sha256":hashlib.sha256(data).hexdigest()
}
(root/"penguinland_55band_runtime_result.json").write_text(json.dumps(report,indent=2)+"\n")
print(json.dumps(report,indent=2))
PY
