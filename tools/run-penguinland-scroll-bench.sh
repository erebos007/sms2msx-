#!/bin/sh
set -eu
if [ "$#" -ne 2 ]; then
  echo "usage: run-penguinland-scroll-bench.sh ROM MACHINE" >&2
  exit 2
fi
HERE=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$HERE/tools/env.sh"
cd "$HERE"
ROM=$(realpath "$1")
MACHINE=$2
test -s "$ROM" || { echo "Missing scrolling benchmark ROM: $ROM" >&2; exit 2; }
mkdir -p build
rm -f build/penguinland_scroll_bench_result.bin build/penguinland_scroll_bench_result.txt
timeout 150s xvfb-run -a "$OPENMSX_HOME/bin/openmsx" \
  -machine "$MACHINE" -cart "$ROM" \
  -script tests/vdp/capture_penguinland_scroll_bench.tcl \
  >build/openmsx_penguinland_scroll_bench.log 2>&1
MACHINE_NAME="$MACHINE" ROM_PATH="$ROM" python3 - <<'PY'
from pathlib import Path
import hashlib, json, os

data = (Path("build") / "penguinland_scroll_bench_result.bin").read_bytes()
assert len(data) == 84, f"unexpected result size: {len(data)}"
assert data[0] == 0xA5, f"missing completion marker: {data.hex()}"
assert data[1] == 0x5A, f"benchmark expectation check failed: 0x{data[1]:02X}"
assert data[2] == 5, f"scenario count: {data[2]}"
assert data[3] == 4, f"command budget: {data[3]}"

expected_speeds = [2, 4, 5, 6, 8]
scenarios = []
for i, speed in enumerate(expected_speeds):
    r = data[4 + i * 16 : 4 + (i + 1) * 16]
    assert r[0] == speed, f"scenario {i}: speed code {r[0]}, expected {speed}"
    expected_pass = speed <= 4
    assert r[1] == int(expected_pass), f"scenario {i}: incorrect expected classification"
    assert r[2] == int(expected_pass), f"scenario {i}: unexpected observed classification"
    assert r[3] == 0, f"scenario {i}: runtime fault {r[3]}"
    frames = r[4] | (r[5] << 8)
    commands = r[6] | (r[7] << 8)
    exposures = r[8] | (r[9] << 8)
    min_ready = r[10]
    max_request_wait = r[11]
    overruns = r[12]
    slack = int.from_bytes(r[13:15], "little", signed=True)
    first_bad = None if r[15] == 0xFF else r[15]
    assert commands == 3520, f"scenario {i}: executed {commands} commands"
    assert overruns == 0, f"scenario {i}: {overruns} VBlank overruns"
    assert min_ready >= 15, f"scenario {i}: only {min_ready} ring slots ready"
    assert (exposures == 0 if expected_pass else exposures > 0), (
        f"scenario {i}: unexpected exposure count {exposures}"
    )
    assert (first_bad is None if expected_pass else first_bad is not None), (
        f"scenario {i}: first exposed band {first_bad} contradicts classification"
    )
    assert (slack >= 0 if expected_pass else slack < 0), (
        f"scenario {i}: min deadline slack {slack}px contradicts classification"
    )
    scenarios.append({
        "speed_px_per_frame": speed / 4,
        "expected_sustainable": expected_pass,
        "observed_sustainable": bool(r[2]),
        "frames_including_preload": frames,
        "hmmm_commands": commands,
        "unloaded_band_exposures": exposures,
        "minimum_ready_ring_slots": min_ready,
        "maximum_request_wait_frames": max_request_wait,
        "vblank_overruns": overruns,
        "minimum_prefetch_deadline_slack_px": slack,
        "first_exposed_world_band": first_bad,
    })

report = {
    "machine": os.environ["MACHINE_NAME"],
    "emulator": "openMSX 22.0",
    "result": "PASS",
    "band_height_px": 16,
    "screen_height_px": 212,
    "ring_height_px": 256,
    "hmmm_commands_per_band": 64,
    "hmmm_budget_per_frame": 4,
    "theoretical_sustained_limit_px_per_frame": 1.0,
    "scenarios": scenarios,
    "rom_sha256": hashlib.sha256(Path(os.environ["ROM_PATH"]).read_bytes()).hexdigest(),
    "result_block_sha256": hashlib.sha256(data).hexdigest(),
}
Path("build/penguinland_scroll_bench_result.json").write_text(
    json.dumps(report, indent=2) + "\n"
)
print(json.dumps(report, indent=2))
PY
