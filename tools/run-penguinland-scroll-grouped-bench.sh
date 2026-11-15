#!/bin/sh
set -eu
if [ "$#" -ne 2 ]; then
  echo "usage: run-penguinland-scroll-grouped-bench.sh ROM MACHINE" >&2
  exit 2
fi
HERE=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$HERE/tools/env.sh"
cd "$HERE"
ROM=$(realpath "$1")
MACHINE=$2
test -s "$ROM" || { echo "Missing grouped scrolling benchmark ROM: $ROM" >&2; exit 2; }
mkdir -p build
rm -f build/penguinland_scroll_grouped_bench_result.bin build/penguinland_scroll_grouped_bench_result.txt
timeout 150s xvfb-run -a "$OPENMSX_HOME/bin/openmsx" \
  -machine "$MACHINE" -cart "$ROM" \
  -script tests/vdp/capture_penguinland_scroll_grouped_bench.tcl \
  >build/openmsx_penguinland_scroll_grouped_bench.log 2>&1
MACHINE_NAME="$MACHINE" ROM_PATH="$ROM" python3 - <<'PY'
from pathlib import Path
import hashlib, json, os

data = (Path("build") / "penguinland_scroll_grouped_bench_result.bin").read_bytes()
assert len(data) == 84, f"unexpected result size: {len(data)}"
assert data[0] == 0xA5, f"missing completion marker: {data.hex()}"
assert data[1] == 0x5A, f"grouped benchmark expectation check failed: 0x{data[1]:02X}"
assert data[2] == 5, f"scenario count: {data[2]}"
assert data[3] == 4, f"command budget: {data[3]}"

expected_speeds = [4, 6, 8, 9, 10]
scenarios = []
for i, speed_q in enumerate(expected_speeds):
    r = data[4 + i * 16 : 4 + (i + 1) * 16]
    assert r[0] == speed_q, f"scenario {i}: speed code {r[0]}, expected {speed_q}"
    speed = speed_q / 4
    expected_pass = speed <= 2.0
    assert r[1] == int(expected_pass), f"scenario {i}: incorrect expected classification"
    assert r[2] == int(expected_pass), f"scenario {i}: unexpected observed classification"
    assert r[3] == 0, f"scenario {i}: scheduler/runtime fault {r[3]}"
    frames = r[4] | (r[5] << 8)
    commands = r[6] | (r[7] << 8)
    exposures = r[8] | (r[9] << 8)
    min_ready = r[10]
    max_request_wait = r[11]
    overruns = r[12]
    slack = int.from_bytes(r[13:15], "little", signed=True)
    first_bad = None if r[15] == 0xFF else r[15]
    assert commands == 1794, f"scenario {i}: executed {commands} grouped HMMM commands"
    assert min_ready >= 8, f"scenario {i}: only {min_ready} ring slots ready"
    if expected_pass:
        assert exposures == 0, f"scenario {i}: {exposures} visible band misses"
        assert overruns == 0, f"scenario {i}: {overruns} VBlank overruns"
        assert first_bad is None, f"scenario {i}: unexpected first missing band {first_bad}"
        assert slack >= 0, f"scenario {i}: negative deadline slack {slack}px"
    else:
        assert exposures > 0 or overruns > 0, (
            f"scenario {i}: faster rate unexpectedly passed all checks"
        )
    scenarios.append({
        "speed_px_per_frame": speed,
        "expected_sustainable": expected_pass,
        "observed_sustainable": bool(r[2]),
        "frames_including_preload_and_drain": frames,
        "grouped_hmmm_commands": commands,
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
    "total_grouped_hmmm_commands": 1794,
    "mean_grouped_hmmm_commands_per_band": 1794 / 55,
    "hmmm_budget_per_frame": 4,
    "tested_speed_px_per_frame": [1.0, 1.5, 2.0, 2.25, 2.5],
    "scenarios": scenarios,
    "rom_sha256": hashlib.sha256(Path(os.environ["ROM_PATH"]).read_bytes()).hexdigest(),
    "result_block_sha256": hashlib.sha256(data).hexdigest(),
}
Path("build/penguinland_scroll_grouped_bench_result.json").write_text(
    json.dumps(report, indent=2) + "\n"
)
print(json.dumps(report, indent=2))
PY
