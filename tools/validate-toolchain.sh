#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$HERE/tools/env.sh"
mkdir -p "$HERE/build/toolchain-smoke"
cd "$HERE/build/toolchain-smoke"
z88dk-z80asm -b -oassembler-smoke.bin "$HERE/tests/cpu/z80_assembler_smoke.asm"
printf '\363\076\102\062\000\300\373\311' > expected.bin
cmp assembler-smoke.bin expected.bin
python3 "$HERE/tools/test-hmmm-command-generator.py"
python3 -m unittest discover -s "$HERE/tests" -p 'test_penguinland_initial_vdp.py' -v
python3 -m unittest discover -s "$HERE/tests" -p 'test_level01_hmmm_atlas_packer.py' -v
python3 -m unittest discover -s "$HERE/tests" -p 'test_level01_screen4_g3_packer.py' -v
python3 -m unittest discover -s "$HERE/tests" -p 'test_sms_cram_to_v9938.py' -v
python3 -m unittest discover -s "$HERE/tests" -p 'test_screen4_g3_sprite_layout.py' -v
python3 -m unittest discover -s "$HERE/tests" -p 'test_gearsystem_palette_trace.py' -v
python3 -m unittest discover -s "$HERE/tests/gearsystem" -p 'test_gameplay_analysis.py' -v
sh "$HERE/tools/build-penguinland-55band-probe-smoke.sh"
zcc +msx -subtype=rom2 -create-app -o msx2-smoke "$HERE/tests/cpu/msx2_rom_smoke.c"
test -s msx2-smoke.rom
test "$(wc -c < msx2-smoke.rom)" -eq 16384
zcc +msx -subtype=rom2 -create-app -I"$HERE/src/backend/msx2" -o vdp-probe \
  "$HERE/tests/vdp/v9938_vram_probe.c" "$HERE/src/backend/msx2/vdp.c"
test -s vdp-probe.rom
test "$(wc -c < vdp-probe.rom)" -eq 16384
zcc +msx -subtype=rom2 -create-app -Isrc/backend/msx2 -o screen5-probe \
  "$HERE/tests/vdp/v9938_screen5_coord_hmmm_probe.c" "$HERE/src/backend/msx2/vdp.c"
test -s screen5-probe.rom
test "$(wc -c < screen5-probe.rom)" -eq 16384
zcc +msx -subtype=rom2 -create-app -o msx2-tile-sprite-visual-smoke \
  "$HERE/tests/vdp/msx2_tile_sprite_visual_smoke.c"
test -s msx2-tile-sprite-visual-smoke.rom
test "$(wc -c < msx2-tile-sprite-visual-smoke.rom)" -eq 16384
zcc +msx -subtype=rom2 -create-app -Isrc/backend/msx2 -o vram-bank-isolation-probe \
  "$HERE/tests/vdp/v9938_vram_bank_isolation_probe.c" "$HERE/src/backend/msx2/vdp.c"
test -s vram-bank-isolation-probe.rom
test "$(wc -c < vram-bank-isolation-probe.rom)" -eq 16384
sh "$HERE/tools/build-screen4-penguinland-tile-preview.sh"
zcc +msx -subtype=rom2 -create-app -I"$HERE/build/screen4-assets" -o screen4-g3-sprite-mode2 \\
  "$HERE/tests/vdp/screen4_g3_sprite_mode2_probe.c" "$HERE/src/backend/msx2/vdp.c"
test -s screen4-g3-sprite-mode2.rom
test "$(wc -c < screen4-g3-sprite-mode2.rom)" -eq 16384
zcc +msx -subtype=rom2 -create-app -I"$HERE/build/screen4-assets" -o screen4-g3-world-row-stream \\
  "$HERE/tests/vdp/screen4_g3_world_row_stream_probe.c" "$HERE/src/backend/msx2/vdp.c"
test -s screen4-g3-world-row-stream.rom
test "$(wc -c < screen4-g3-world-row-stream.rom)" -eq 16384
zcc +msx -subtype=rom2 -create-app -o generic-page3-ram-probe \
  "$HERE/tests/memory/generic_page3_ram_probe.c"
test -s generic-page3-ram-probe.rom
test "$(wc -c < generic-page3-ram-probe.rom)" -eq 16384
zcc +msx -subtype=rom2 -create-app -o page3-slot-probe \
  "$HERE/tests/memory/page3_slot_probe.c"
test -s page3-slot-probe.rom
test "$(wc -c < page3-slot-probe.rom)" -eq 16384
if [ "${SMS2MSX_RUN_OPENMSX:-0}" = "1" ] && command -v openmsx >/dev/null 2>&1 && command -v xvfb-run >/dev/null 2>&1; then
  test -f "$OPENMSX_SYSTEM_DATA/machines/Sony_HB-F1.xml"
  test -f "$OPENMSX_SYSTEM_DATA/systemroms/hb-f1_basic-bios2.rom"
  xvfb-run -a openmsx -machine Sony_HB-F1 -cart "$HERE/build/toolchain-smoke/msx2-smoke.rom" \
    -command "after 2000 {exit}"
  echo "PASS: openMSX Sony HB-F1 initialized and accepted the ROM2 cartridge."
fi
echo "PASS: Z80 assembler, MSX2 C compile/link, V9938 backend and diagnostic ROM builds."
