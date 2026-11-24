# Agent A — A002 H32 WORLD/PNT and graphic conversion checkpoint (2026-11-24)

| Field | Value |
|---|---|
| TASK_ID | A002-H32-WORLD-PNT |
| OWNER | Agent A (MSX2 development) |
| STATUS | PARTIAL / DRAFT — native integration tested; ROM/SAT wiring NOT DONE |
| BASE_SHA | `fb0a3fddc248a3255dcc47fc128c52ee3cc23463` (main at A002 resumption) |
| HEAD_SHA | PR54 branch source up to `fffecd156c8a15269e67e2b6975a8d331b353d4d` (report commit follows) |
| DEPENDENCIES | H32 original SMS witness (merged PR45); existing terrain_mutation_world, PNT scheduler, actual SMS push guard and 25h fall law (B); local pinned Z88DK toolchain |
| LAST_UPDATE_UTC | 2026-11-24T13:13:00Z (report authorship; not source-run timestamp) |
| NEXT_ACTION | Integrate four H32 SCREEN4 tiles into bank3 atlas and then opt-in gameplay/SAT, compile ASCII8/ASCII16, replay positive/negative inputs |

## Implemented in this checkpoint

1. `games/PenguinLand/runtime/rock40_h32_world.[ch]`: callback to existing `pl_terrain_world_set2x2()`; preflight all four class40 cells, valid aligned coordinates, WORLD/PNT pointers, scroll limit, scheduler not pending. Queues four logical WORLD/PNT updates; does **not** perform direct VRAM I/O or claim physical four-byte atomicity.
2. `tests/test_rock40_h32_world.c`: isolated native host test links the production `terrain_mutation_world.c` editor, H32 code and callback; mocks only `pl_pnt_dirty_edit` to record four visual WORLD changes. Rejects pending scheduler, observes four class40→00 edits and four supplied visual IDs, prevents duplicate transition. **Test visual IDs are intentionally sentinel values, not source art.**
3. `tools/mapper/derive_h32_rock40_art.py`: hash-gated private-ROM reader for original SMS namewords `033C,033D,033E,033F`; Mode4 horizontal-flip bit9 explicitly applied before SCREEN4 G3 conversion. Writes only local derived images and manifest. Does not check copyrighted assets into Git.
4. Public H32 headers annotate `PL_RUNTIME_ABI` so banked cross-calls can be compiled correctly once full Z80 linkage is available. This annotation is *not* a substitute for an actual z88dk link test.

## Executed validations (local)

- GCC C99 `-Wall -Wextra -Werror -fsanitize=undefined -fno-sanitize-recover=all`, original H32 state22→25 host test: **PASS**.
- Same compiler, production `terrain_mutation_world.c` with H32 bridge and a queue test-double: **PASS**; pending guard, all four WORLD/PNT cells, one-shot semantics.
- User-owned original SMS ROM locally checked: size 131072 and SHA256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`. H32 conversion checks background SHA `78a4940099de08124a670fdcf787f0526967c8a1cef03092880c2219801c6d77`.
- Derived **4×8** SCREEN4/G3 bytes each for bitmap and color (32+32 bytes) from source `033C..033F` with horizontal flip: bitmap SHA256 `f1b28b95f332bc172c9eb2c97088f8ee10c7a26e5f35d10e59d6178d195ea657`; color SHA256 `9c2cc1284b770fc36fe8d388e3008d3227b52fa12cf120cde18f8a4ab31c1e74`; 11/256 original source pixels lost by two-colour-per-scanline approximation. The produced graphics bytes are not committed.
- DevLab offline archive integrity and pinned Bison/Flex parser preflight **PASS**. Initial source compilation of z88dk 2.5 exceeded bounded local execution time; terminated before full compiler/linker was available. **No Z80 compilation, ROM rebuild or openMSX H32 test is claimed.**

## Outstanding blockers / safety

- The existing bank3 asset generator expects **110** G3 patterns × 8 bytes per section. H32's four new graphics must be appended as verified IDs (expected 110..113 if unique), and bank3 generator and upload length changed together; otherwise the current prototype cannot show the correct terrain replacement. This is not done.
- A source-derived trigger guard for physical player push (Button1+Left) remains pending; synthetic authorization only in isolated host tests. Do not confuse the separate H19 Button2 class40 path.
- Actor 25h falling law and Gangow31 contact + delayed +200 packed-BCD state remain missing; do not substitute egg gravity for rock physics without source proof.
- Sprite packing currently has an egg/penguin-sized actor array; expansion must be measured, including SAT/color buffer boundaries, fixed CODE <0x5F00, bank4 CODE+RODATA <0x4000, and bank placement. No ROM performance assumptions.
- No private SMS ROM, BIOS or derived binary asset published. No GitHub Action triggered, no merge, no change to codex/* or PR53.

## Exact native test recipes

```sh
gcc -std=c99 -Wall -Wextra -Werror -fsanitize=undefined -fno-sanitize-recover=all \
 -I tests/stubs -I games/PenguinLand/runtime \
 games/PenguinLand/runtime/rock40_h32.c \
 games/PenguinLand/runtime/rock40_h32_world.c \
 games/PenguinLand/runtime/terrain_mutation_world.c \
 tests/test_rock40_h32_world.c -o /tmp/h32-world
/tmp/h32-world
python3 tools/mapper/derive_h32_rock40_art.py \
 --sms-rom /private/Penguin-Land.sms --out /tmp/h32-art
```
Native host test requires header stubs or the usual host-compatible `PL_RUNTIME_ABI` setup; all runtime object files above are actual production source. Full Z88DK build is not yet available in this checkpoint.
