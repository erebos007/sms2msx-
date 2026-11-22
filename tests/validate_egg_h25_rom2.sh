#!/bin/sh
# Local z88dk +msx ROM2 and openMSX smoke; does not run Penguin Land MegaROM.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT HUP INT TERM
: "${OPENMSX_SYSTEM_DATA:?openMSX share path required}"
ZCC=${ZCC:-zcc}
OPENMSX=${OPENMSX_BIN:-openmsx}
"$ZCC" +msx -subtype=rom2 -create-app \
  -I"$ROOT/games/PenguinLand/runtime" -o "$TMP/egg" \
  "$ROOT/tests/test_egg_state12_rom.c" \
  "$ROOT/games/PenguinLand/runtime/egg_state12.c" \
  "$ROOT/games/PenguinLand/runtime/egg_state12_prefilter.c"
test "$(wc -c < "$TMP/egg.rom" | tr -d ' ')" = 16384
sha256sum "$TMP/egg.rom"
export SMS2MSX_EGG_RESULT_FILE="$TMP/result.txt"
export SDL_AUDIODRIVER=${SDL_AUDIODRIVER:-dummy}
export SDL_VIDEODRIVER=${SDL_VIDEODRIVER:-x11}
if command -v xvfb-run >/dev/null 2>&1; then
  xvfb-run -a "$OPENMSX" -machine C-BIOS_MSX2 -cart "$TMP/egg.rom" \
    -script "$ROOT/tests/egg_state12_rom_smoke.tcl" > "$TMP/openmsx.log" 2>&1
else
  "$OPENMSX" -machine C-BIOS_MSX2 -cart "$TMP/egg.rom" \
    -script "$ROOT/tests/egg_state12_rom_smoke.tcl" > "$TMP/openmsx.log" 2>&1
fi
printf '165\n0\n3\n0\n0\n18\n' > "$TMP/expected.txt"
if ! cmp -s "$TMP/expected.txt" "$TMP/result.txt"; then
  echo 'FAIL: ROM2 RAM diagnostic mismatch'; cat "$TMP/result.txt"; exit 1
fi
echo 'PASS ROM2 openMSX: A5 00 03 00 00 12; egg remains state12'