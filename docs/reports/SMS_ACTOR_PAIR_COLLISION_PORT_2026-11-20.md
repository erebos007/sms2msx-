# Penguin Land — SMS actor-pair collision port (0BEEh/0C37h)

Date: 2026-11-20. Scope: ROM-derived interaction geometry, not terrain collision semantics.

## Primary evidence already documented

- `games/PenguinLand/reverse-engineering/ACTOR_PAIR_INTERACTION_0BEE_AND_C28C_2026-11-19.md`: Z80 routine at 0BEEh, comparator 0C88h, helper 0C9Dh and interval builder 0CA9h. Original SMS ROM SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- `games/PenguinLand/reverse-engineering/ACTOR_INTERACTION_RESPONSE_0C37_IX23_2026-11-19.md`: point test at 0C37h and downstream IX+23 uses.
- These existing byte-level reports were reused; no new direct SMS ROM extraction was possible/necessary for this narrow port. No ROM image is shipped or committed.

## Implemented

`games/PenguinLand/runtime/actor_pair.{h,c}` contains:

- `pl_sms_interval_carry(H,L,D,E)`: exact unsigned 8-bit carry from the 0C88h helper, including rollover behavior; **not** a generic bounding-box predicate.
- `pl_sms_actor_pair_check(source, target)`: vertical point `source.Y + source.+11 + source.+12` vs target interval `[target.Y + target.+11, + target.+12)`, then horizontal interval relation with offsets +13 and extents +14. On success set `target.+22=1` and `target.+23=source.+00`; on failure clear only `target.+22`, preserving +23. Byte additions wrap modulo 256.
- `pl_sms_point_in_actor(X,Y,target)`: source-derived 0C37h point-in-target-interval test, no mutation.

All source data are explicit raw SMS actor fields. **The module does not assert that field +12/+14 are physical pixel hitbox dimensions or that the coordinates are world-space.** Original actor record decoding and runtime placement remain separate tasks. Port fidelity to the branch-level byte semantics: high confidence; semantic interpretation of extent fields: not yet established.

## Tests actually run

1. Native C (`gcc -std=c99 -Wall -Wextra -Werror -fsanitize=undefined`): 65,536 deterministic H/D combinations, additional L/E variations, 8-bit wrap cases, vertical/horizontal miss, success flags and other subtype retention, 0C37h boundary tests. PASS.
2. `sh devlab/validate-local.sh`: **43 tests PASS**, Python/JSON syntaxes and scenario bounds PASS.
3. z88dk 2.5 ROM2 16,384 bytes: extended `tests/vdp/penguinland_runtime_kernel_smoke.c` links `actor_sim`, `world_collision`, `cameel_timer`, **and `actor_pair`**. Executed under openMSX 22.0, C-BIOS MSX2 (V9938, 128 KiB VRAM). Result **`11 01 00 FF 07 01 01 35`**, exact 8/8 bytes. The first five bytes preserve the earlier actor/egg/Cameel test, last three verify collision return=1, target.+22=1, target.+23=35h. PASS.
4. No GitHub Actions. No physical MSX2 test. No rerun of the old 688-frame streamer, which was untouched.

### Reproduction

```sh
sh devlab/validate-local.sh
# When the pinned full z88dk source-tree build, not installed prefix, is present:
Z88DK_HOME="$PWD/.tools/build/z88dk-src/z88dk" sh tools/run-penguinland-runtime-kernel-smoke.sh
```

Hashes (SHA-256):

- `actor_pair.c`: `7d310ec9cefd0cbc63228f578cb5e11e187076cb5048eb906ab9225eb6ea057c`
- `actor_pair.h`: `fa3398c27dae2c62b8eaf886e15968ad40434e7c26990a1cf4445984bcb3afc9`
- `tests/test_penguinland_actor_pair.py`: `5ce180aa6354d3c2e6e59b8efc8b9f6638a1dfbf920fabc4b258e6bf73614279`
- ROM2 `build/runtime-kernel-smoke/smoke.rom`: `35ae09a21f01c70f16eb2ef17a92db1f14a94cbf620cad908f6dee2df6ae20c2`
- Result `build/runtime-kernel-smoke/result.bin`: `70ff8b0a05dde75557816d00c9fd377f1271ed82c56faaf04292e8f894a9c10f`

## Next branch point

To integrate into gameplay, decode the SMS actor fields +06/+08/+11..+14 from a **real gameplay trace** and establish coordinate-space association with the SCREEN4 world map. Do not treat graphic pattern IDs as solid cells; tile solidity/digging behavior needs independent SMS evidence. Then connect the collision event and Cameel actor allocation to the frame-loop, with a separate PNT dirty-tile path. Targeted openMSX and one Panasonic A1-WSX test after the interactive prototype stabilizes.
