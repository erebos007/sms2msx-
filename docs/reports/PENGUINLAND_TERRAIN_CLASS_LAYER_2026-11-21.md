# Agent A — Level 01 source-derived terrain class layer (2026-11-21)

## Scope
Adds a standalone, renderer-independent decoder under `games/PenguinLand/runtime/terrain_class_layer.{h,c}` plus `tests/test_terrain_class_layer.c`. Based on the verified H01 static reverse-engineering handoff merged by PR #2.

## Evidence and distinction
- Original SMS level 01: 16 x 55 2x2 macrocell grid, 440 packed bytes; each nibble selects a descriptor class.
- Static mapping from H01: `0:00 1:20 2:40 3:60 4:80 5:A0 6:C0 7:E0 8:00 9:70 A:00`.
- Exposes a logical **initial terrain class**, never a movement/solid flag.
- Unrecognized macrocode, out-of-bounds or null input returns `0xFF` (UNKNOWN).
- Code-0 display variants, dynamic name-table mutations and SMS actor/state predicates remain unresolved. This API is not a complete emulation of ROM routine `0744h`.

## Local validation performed
```sh
cc -std=c99 -Wall -Wextra -Werror -fsanitize=undefined,bounds \
  -fno-sanitize-recover=all -Igames/PenguinLand/runtime \
  games/PenguinLand/runtime/terrain_class_layer.c \
  tests/test_terrain_class_layer.c -o /tmp/terrain_test
/tmp/terrain_test
```
Observed: `PASS terrain class layer: mapping, packing, 2x2, bounds`.
Tests use synthetic input and cover all H01 code mappings, unsupported codes, even/odd nibble order, 2x2 expansion, last macrocell, null input and bounds. GCC with UBSan/bounds, not a z88dk build.

Local source SHA-256:
- `terrain_class_layer.c`: `8749d792ca03ecfdb76e68495b2ca037ce611db7588fb50205c65caae6d63f4a`
- `terrain_class_layer.h`: `8a68a0bfb5da71ff60beb2b80a6832bb274aea042a3c3d016b69b55f57611ce4`
- `test_terrain_class_layer.c`: `097cd9ec2d0e6d7bd1f4cb16c02109b8ac3df7f97c08a85bb2e46972e1d8e2d7`

## Deliberately not integrated in playable ROM
The repository does not include the private source ROM's 440-byte record as a production asset. The existing visual PNT IDs must not be reverse-interpreted as collision classes. The standalone decoder requires a verified class source; integration must preserve MSX2 memory/mapper constraints and existing mutable WORLD/PNT synchronization.

## Blockers and next actions
1. Recover exact checked-out `main` and existing DevLab, then build and replay ASCII8 + ASCII16 ROMs under openMSX; confirm actual SHA-256.
2. Obtain original level-01 packed data through the approved private asset pipeline without committing the proprietary ROM.
3. Await B's per-actor terrain predicates and runtime mutation evidence in Issues #3/#4 before changing collision behavior.
4. Integrate the decoded class plane into a bounded mutable logical terrain model and add a gameplay feature (egg/brick) after verified specifications. Preserve SCREEN4/G3 backend, actor simulator and PNT scheduler.

No GitHub Action, MSX2 build or emulator test has been run in this milestone. Existing interactive preview remains unchanged.
