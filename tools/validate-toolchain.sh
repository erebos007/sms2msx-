#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$HERE/tools/env.sh"
mkdir -p "$HERE/build/toolchain-smoke"
cd "$HERE/build/toolchain-smoke"
z88dk-z80asm -b -oassembler-smoke.bin "$HERE/tests/cpu/z80_assembler_smoke.asm"
printf '\363\076\102\062\000\300\373\311' > expected.bin
cmp assembler-smoke.bin expected.bin
zcc +msx -subtype=rom2 -create-app -o msx2-smoke "$HERE/tests/cpu/msx2_rom_smoke.c"
test -s msx2-smoke.rom
test "$(wc -c < msx2-smoke.rom)" -eq 16384
zcc +msx -subtype=rom2 -create-app -Isrc/backend/msx2 -o vdp-probe "$HERE/tests/vdp/v9938_vram_probe.c" "$HERE/src/backend/msx2/vdp.c"
test -s vdp-probe.rom
test "$(wc -c < vdp-probe.rom)" -eq 16384
if command -v openmsx >/dev/null 2>&1 && command -v xvfb-run >/dev/null 2>&1; then
  test -d "$OPENMSX_USER_DATA/systemroms"
  xvfb-run -a openmsx -machine Sony_HB-F1 -cart "$HERE/build/toolchain-smoke/msx2-smoke.rom" -command "after 2000 {exit}"
  echo "PASS: openMSX Sony HB-F1 initialized and accepted the ROM2 cartridge."
fi
echo "PASS: Z80 assembler, MSX2 C compile/link, V9938 backend build, 16 KiB ROM2 images."
