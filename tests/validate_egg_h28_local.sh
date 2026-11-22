#!/bin/sh
# H28 local C99 source-branch model; never substitutes for original Gearsystem trace.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
CC=${CC:-cc}
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT HUP INT TERM
FLAGS='-std=c99 -Wall -Wextra -Werror -fsanitize=undefined,bounds -fno-sanitize-recover=all'
INC="-I$ROOT/games/PenguinLand/runtime"
$CC $FLAGS $INC \
 "$ROOT/games/PenguinLand/runtime/egg_state12.c" \
 "$ROOT/games/PenguinLand/runtime/egg_state12_world.c" \
 "$ROOT/games/PenguinLand/runtime/egg_state12_prefilter.c" \
 "$ROOT/games/PenguinLand/runtime/egg_state12_step.c" \
 "$ROOT/tests/test_egg_h28_transition.c" -o "$TMP/h28"
"$TMP/h28"
$CC $FLAGS $INC \
 "$ROOT/games/PenguinLand/runtime/egg_state12.c" \
 "$ROOT/games/PenguinLand/runtime/egg_state12_world.c" \
 "$ROOT/games/PenguinLand/runtime/egg_state12_prefilter.c" \
 "$ROOT/games/PenguinLand/runtime/egg_state12_step.c" \
 "$ROOT/games/PenguinLand/runtime/button2_terrain.c" \
 "$ROOT/tests/test_egg_h28_h23_gameplay.c" -o "$TMP/h28_h23"
"$TMP/h28_h23"
if [ -n "${SMS2MSX_ORIGINAL_SMS_ROM:-}" ]; then
  python3 "$ROOT/tests/verify_h28_source.py" "$SMS2MSX_ORIGINAL_SMS_ROM"
else
  echo 'NOTE original SMS opcode verification not run; set SMS2MSX_ORIGINAL_SMS_ROM'
fi