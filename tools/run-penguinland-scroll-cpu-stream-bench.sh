#!/bin/sh
set -eu
if [ "$#" -ne 2 ]; then
  echo "usage: run-penguinland-scroll-cpu-stream-bench.sh ROM MACHINE" >&2
  exit 2
fi
HERE=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$HERE/tools/env.sh"
cd "$HERE"
ROM=$(realpath "$1")
MACHINE=$2
test -s "$ROM" || { echo "Missing CPU streaming benchmark ROM: $ROM" >&2; exit 2; }
mkdir -p build
rm -f build/penguinland_scroll_cpu_stream_bench_result.bin build/penguinland_scroll_cpu_stream_bench_result.txt
timeout 150s xvfb-run -a "$OPENMSX_HOME/bin/openmsx" \
  -machine "$MACHINE" -cart "$ROM" \
  -script tests/vdp/capture_penguinland_scroll_cpu_stream_bench.tcl \
  >build/openmsx_penguinland_scroll_cpu_stream_bench.log 2>&1
MACHINE_NAME="$MACHINE" ROM_PATH="$ROM" python3 - <<'PY'
from pathlib import Path
import hashlib, json, os

data = (Path("build") / "penguinland_scroll_cpu_stream_bench_result.bin").read_bytes()
assert len(data) == 40, f"unexpected result size: {len(data)} ({data.hex()})"
assert data[0] == 0xA5, f"missing completion marker: {data.hex()}"
diagnostic = data[28:40]
diag = {
    "target_record": diagnostic[:7].hex(),
    "predicate_mask": f"0x{diagnostic[7]:02X}",
    "target_pass_snapshot": diagnostic[8],
    "header_marker_before_assignment": diagnostic[9],
    "stress_speed": diagnostic[10],
    "stress_pass": diagnostic[11],
}
assert data[1] == 0x5A, (
    f"2 px/frame CPU-stream target failed: {data.hex()}; "
    f"marker diagnostics: {json.dumps(diag, sort_keys=True)}"
)
assert data[2] == 2, f"scenario count: {data[2]}"
assert data[3] == 128, f"line buffer width: {data[3]}"

scenarios = []
for i, expected_speed in enumerate((2, 4)):
    r = data[4 + i * 12 : 4 + (i + 1) * 12]
    assert r[0] == expected_speed, f"scenario {i}: speed {r[0]}"
    frames = r[4] | (r[5] << 8)
    errors = r[6] | (r[7] << 8)
    assert r[1] == 1, f"{expected_speed} px/frame was not sustained: {r.hex()}"
    assert r[2] == 0, f"{expected_speed} px/frame crossed the VBlank/border deadline: {r.hex()}"
    assert errors == 0, f"{expected_speed} px/frame pixel mismatch in final ring: {r.hex()}"
    assert r[3] == 1, f"{expected_speed} px/frame upload missed the next VBlank deadline"
    expected_frames = 334 if expected_speed == 2 else 167
    assert frames == expected_frames, (
        f"{expected_speed} px/frame: expected {expected_frames} frame steps, got {frames}"
    )
    scenarios.append({
        "speed_px_per_frame": expected_speed,
        "sustainable_within_vertical_retrace": bool(r[1]),
        "next_vblank_deadline_misses": r[2],
        "upload_completed_before_next_vblank": bool(r[3]),
        "frames": frames,
        "pixel_byte_mismatches": errors,
        "first_overrun_frame": None if r[8] == 0xFF else r[8],
        "first_bad_world_line": None if r[9] == 0xFF and r[10] == 0xFF else r[9] | (r[10] << 8),
        "first_bad_byte_in_line": None if r[11] == 0xFF else r[11],
    })

report = {
    "machine": os.environ["MACHINE_NAME"],
    "emulator": "openMSX 22.0",
    "result": "PASS",
    "method": "CPU scanline synthesis and OTIR to V9938 port 0x98 during active display, writing only off-screen ring rows",
    "target_speed_px_per_frame": 2,
    "bytes_uploaded_per_streaming_frame": 256,
    "initial_prefetch_rows": 256,
    "streaming_starts_after_scroll_px": 44,
    "initial_ring_prefill_bytes": 32768,
    "screen_height_px": 212,
    "ring_height_px": 256,
    "scroll_distance_px": 668,
    "target_frames": 334,
    "scenarios": scenarios,
    "rom_sha256": hashlib.sha256(Path(os.environ["ROM_PATH"]).read_bytes()).hexdigest(),
    "result_block_sha256": hashlib.sha256(data).hexdigest(),
    "completion_marker_diagnostics": diag,
}
Path("build/penguinland_scroll_cpu_stream_bench_result.json").write_text(
    json.dumps(report, indent=2) + "\n"
)
print(json.dumps(report, indent=2))
PY
