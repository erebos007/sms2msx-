#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$ROOT/tools/env.sh"
cd "$ROOT"
mkdir -p build
"$Z88DK_HOME/bin/zcc" +msx -subtype=rom2 -create-app \
  -o build/screen4-vram-bank-smoke \
  tests/vdp/screen4_vram_bank_smoke.c src/backend/msx2/vdp.c
ROM=build/screen4-vram-bank-smoke.rom
test -s "$ROM"
SIZE=$(wc -c < "$ROM" | tr -d ' ')
[ "$SIZE" = 16384 ] || { echo "Expected 16 KiB ROM2, got $SIZE" >&2; exit 1; }
sha256sum "$ROM"
