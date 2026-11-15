#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$HERE/tools/env.sh"
cd "$HERE"
mkdir -p build/penguinland-probe-smoke build/generated build/toolchain-smoke
python3 - <<'PY'
from pathlib import Path
import zipfile
patterns=bytes((p*29+y*13+b*7)&0xff for p in range(90) for y in range(8) for b in range(4))
entries=[]
for i in range(32*110):
    pid=(i*17+(i//32)*5)%90
    flags=0x1000 if i%3==0 else 0
    entries.append((pid|flags).to_bytes(2,"little"))
tilemap=b"".join(entries)
p=Path("build/penguinland-probe-smoke/synthetic-assets.zip")
with zipfile.ZipFile(p,"w",compression=zipfile.ZIP_STORED) as z:
    z.writestr("level01_patterns_v9938_packed_90.bin",patterns)
    z.writestr("level01_tilemap_v9938_compact.bin",tilemap)
PY
python3 tools/generate-penguinland-55band-probe-assets.py \
  build/penguinland-probe-smoke/synthetic-assets.zip
python3 tools/test-penguinland-55band-assets.py \
  build/penguinland-probe-smoke/synthetic-assets.zip \
  --report build/penguinland-probe-smoke/host-model.json
zcc +msx -subtype=rom2 -create-app -Ibuild/generated -Isrc/backend/msx2 \
  -o build/toolchain-smoke/penguinland-55band-runtime-probe \
  tests/vdp/penguinland_55band_runtime_probe.c games/PenguinLand/runtime/level01_stream.c src/backend/msx2/vdp.c
test -s build/toolchain-smoke/penguinland-55band-runtime-probe.rom
size=$(wc -c < build/toolchain-smoke/penguinland-55band-runtime-probe.rom)
test "$size" -eq 16384
python3 tools/generate-penguinland-55band-probe-assets.py \
  games/PenguinLand/assets/Level1_V9938_runtime_assets_v1.zip.b64
python3 tools/test-penguinland-55band-assets.py \
  games/PenguinLand/assets/Level1_V9938_runtime_assets_v1.zip.b64 \
  --report build/penguinland-probe-smoke/real-assets-host-model.json
zcc +msx -subtype=rom2 -create-app -Ibuild/generated -Isrc/backend/msx2 \
  -o build/toolchain-smoke/penguinland-55band-runtime-probe-real-assets \
  tests/vdp/penguinland_55band_runtime_probe.c games/PenguinLand/runtime/level01_stream.c src/backend/msx2/vdp.c
test -s build/toolchain-smoke/penguinland-55band-runtime-probe-real-assets.rom
real_size=$(wc -c < build/toolchain-smoke/penguinland-55band-runtime-probe-real-assets.rom)
test "$real_size" -eq 16384
zcc +msx -subtype=rom2 -create-app -Ibuild/generated -Isrc/backend/msx2 \
  -o build/toolchain-smoke/penguinland-scroll-bench-real-assets \
  tests/vdp/penguinland_scroll_bench.c games/PenguinLand/runtime/level01_stream.c src/backend/msx2/vdp.c
test -s build/toolchain-smoke/penguinland-scroll-bench-real-assets.rom
bench_size=$(wc -c < build/toolchain-smoke/penguinland-scroll-bench-real-assets.rom)
test "$bench_size" -eq 16384
zcc +msx -subtype=rom2 -create-app -Ibuild/generated -Isrc/backend/msx2 \
  -o build/toolchain-smoke/penguinland-scroll-grouped-bench-real-assets \
  tests/vdp/penguinland_scroll_grouped_bench.c games/PenguinLand/runtime/level01_stream_grouped.c src/backend/msx2/vdp.c
test -s build/toolchain-smoke/penguinland-scroll-grouped-bench-real-assets.rom
test "$(wc -c < build/toolchain-smoke/penguinland-scroll-grouped-bench-real-assets.rom)" -eq 16384
zcc +msx -subtype=rom2 -create-app -Ibuild/generated -Isrc/backend/msx2 \
  -o build/toolchain-smoke/penguinland-scroll-cpu-stream-bench-real-assets \
  tests/vdp/penguinland_scroll_cpu_stream_bench.c games/PenguinLand/runtime/level01_cpu_stream.c src/backend/msx2/vdp.c
test -s build/toolchain-smoke/penguinland-scroll-cpu-stream-bench-real-assets.rom
test "$(wc -c < build/toolchain-smoke/penguinland-scroll-cpu-stream-bench-real-assets.rom)" -eq 16384
echo "PASS: synthetic and real-asset 55-band probes plus the real-asset scrolling benchmark compile to 16 KiB ROM2 images."
