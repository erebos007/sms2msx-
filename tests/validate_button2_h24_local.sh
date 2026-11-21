#!/bin/sh
# Host-side H24 source branch and WORLD/H23 acceptance (no Actions).
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
: "${SMS2MSX_ORIGINAL_SMS_ROM:?Set path to original private Penguin Land SMS ROM}"
: "${Z88DK_HOME:?Set the existing z88dk directory}"
CC=${CC:-cc}
OUT="$ROOT/build/h24-host"
mkdir -p "$OUT"
R="$ROOT/games/PenguinLand/runtime"
# The repository's authoritative opcode verifier, provided by Agent B.
python3 "$ROOT/tools/re/penguinland/verify_h24_button2_geometric_gates.py" "$SMS2MSX_ORIGINAL_SMS_ROM"
"$CC" -std=c99 -Wall -Wextra -Werror -fsanitize=undefined,bounds -fno-sanitize-recover=all -I"$R" \
 "$R/button2_h24_gate.c" "$R/terrain_c0_coordinates.c" \
 "$ROOT/tests/test_button2_h24_gate.c" -o "$OUT/h24_gate"
"$OUT/h24_gate"
"$CC" -std=c99 -Wall -Wextra -Werror -fsanitize=undefined,bounds -fno-sanitize-recover=all -I"$R" \
 "$R/button2_h24_gate.c" "$R/button2_h24_world.c" \
 "$R/button2_terrain.c" "$R/terrain_c0_coordinates.c" \
 "$ROOT/tests/test_button2_h24_world.c" -o "$OUT/h24_world"
"$OUT/h24_world"
"$Z88DK_HOME/bin/zcc" +msx -c -DPL_MUTABLE_BANKED -I"$R" \
  -o "$OUT/button2_h24_gate.o" "$R/button2_h24_gate.c"
"$Z88DK_HOME/bin/zcc" +msx -c -DPL_MUTABLE_BANKED -I"$R" \
  -o "$OUT/button2_h24_world.o" "$R/button2_h24_world.c"
sha256sum "$OUT/button2_h24_gate.o" "$OUT/button2_h24_world.o"