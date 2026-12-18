#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT"
. "$ROOT/tools/env.sh"
out=${1:-build/framework-check}
mkdir -p "$out"
python3 tests/framework/verify_mode4.py

build() {
    sh tools/build-framework-rom.sh "$@"
}

SMS2MSX_CARTRIDGE=ROM2 SMS2MSX_DISPLAY_HZ=60 \
    build "$out/input-edges" -Ca-DSMS2MSX_LOGIC_HZ=30 tests/framework/demo.asm
python3 tests/framework/verify_input_edges.py "$out/input-edges.rom"

for hz in 60 50; do
    for screen in 4 5; do
        image="$out/screen$screen-$hz"
        SMS2MSX_CARTRIDGE=ASCII8 SMS2MSX_DISPLAY_HZ="$hz" \
            build "$image" "-Ca-DSMS2MSX_DEMO_VIDEO=$screen" tests/framework/demo.asm \
            tests/framework/demo_video.asm tests/framework/demo_assets.asm
        python3 tests/framework/verify_runtime.py "$image.rom" "$hz" "$screen" ASCII8
    done
done
