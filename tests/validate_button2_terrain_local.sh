#!/bin/sh
# Local-only H19/H23 Button2 semantics and H10-H14 byte-source checks + mutable WORLD tests.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT HUP INT TERM
CC=${CC:-cc}
R="$ROOT/games/PenguinLand/runtime"
BASE="-std=c99 -Wall -Wextra -Werror -fsanitize=undefined,bounds -fno-sanitize-recover=all -I$R"
# shellcheck disable=SC2086
"$CC" $BASE "$R/button2_terrain.c" "$ROOT/tests/test_button2_terrain.c" -o "$TMP/b2"
"$TMP/b2"
# shellcheck disable=SC2086
"$CC" $BASE "$R/button2_terrain.c" "$R/terrain_mutation_world.c" \
    "$R/pnt_dirty_queue.c" "$R/pnt_frame_scheduler.c" \
    "$R/pnt_ring_recovery.c" "$R/world_collision.c" \
    "$ROOT/tests/test_button2_world.c" -o "$TMP/b2world"
"$TMP/b2world"
if [ -n "${SMS2MSX_ORIGINAL_SMS_ROM:-}" ]; then
    python3 "$ROOT/tests/test_button2_level01_anchors.py" "$SMS2MSX_ORIGINAL_SMS_ROM"
    for script in verify_h10_button2_actions.py verify_h11_overlay_lifetime.py \
                  verify_h12_button2_class40_actor.py verify_h13_class_90_b0.py \
                  verify_h14_state_dispatch.py; do
        python3 "$ROOT/tools/re/penguinland/$script" "$SMS2MSX_ORIGINAL_SMS_ROM"
    done
fi