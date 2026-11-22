#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
CC=${CC:-cc}
TMP=${TMPDIR:-/tmp}/sms2msx-egg-h25-$$
mkdir -p "$TMP"
trap 'rm -rf "$TMP"' EXIT HUP INT TERM
INC="-I$ROOT/games/PenguinLand/runtime"
FLAGS='-std=c99 -Wall -Wextra -Werror -fsanitize=undefined,bounds -fno-sanitize-recover=all'
$CC $FLAGS $INC "$ROOT/games/PenguinLand/runtime/egg_state12.c" "$ROOT/tests/test_egg_state12.c" -o "$TMP/actor"
"$TMP/actor"
$CC $FLAGS $INC "$ROOT/games/PenguinLand/runtime/egg_state12.c" "$ROOT/games/PenguinLand/runtime/button2_terrain.c" "$ROOT/tests/test_egg_h25_h23_bridge.c" -o "$TMP/cross"
"$TMP/cross"
$CC $FLAGS $INC "$ROOT/games/PenguinLand/runtime/egg_state12.c" "$ROOT/games/PenguinLand/runtime/egg_state12_world.c" "$ROOT/tests/test_egg_state12_world.c" -o "$TMP/world"
"$TMP/world"
$CC $FLAGS $INC "$ROOT/games/PenguinLand/runtime/egg_state12_prefilter.c" "$ROOT/tests/test_egg_state12_prefilter.c" -o "$TMP/prefilter"
"$TMP/prefilter"
if [ -n "${SMS2MSX_ORIGINAL_SMS_ROM:-}" ]; then
  python3 "$ROOT/tests/verify_h25_source.py" "$SMS2MSX_ORIGINAL_SMS_ROM"
else
  echo 'NOTE: original SMS ROM byte verification skipped; set SMS2MSX_ORIGINAL_SMS_ROM'
fi