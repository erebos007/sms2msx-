# GNG-08C — projectile default weapon, lossless SAT compaction

2026-12-17. Base f4bb796686e78e897ae2f8dc198f3e908ce8deda. SCREEN5 ASCII8 1 MiB candidate SHA-256 9a63a4d9b77c3a6c9ef5da4a934ada7f1d0dadca4dde252767f23085465c076a. Same private SMS v1.2 and converter/crops as GNG08B; build GNG_SCROLL_STRIPE=48 GNG_SCROLL_OVERLAP=1 GNG_PRESENT_CAP=5 GNG_SPRITE_CONVERTER, --arthur. Full build byte-identical to prototype. No gameplay, palette or pose-record change.

## Evidence and corrective action

Original source C041=0, projectile cells 32,30,28 (three contiguous 8x16 cells), speed observed 4 px/tick during horizontal stationary firing. Source references MOTEUR.md, 2B01/2BA7, 2BC1, asset 1E6AC. In the first corridor, openMSX source SAT at 8400 with logical bank32 guard and actual return EC28: 216 default-weapon cells all present with their original converted masks/inks. Earlier trial sampling at 3CE with unguarded 8400 produced false missing-cell reports (different bank/stale publication); discard that diagnostic. Geometric first-eight admission model identifies 423 potentially rejected nonempty cell-rows.

Narrow implementation: merge consecutive cells 32(right),30(left) only for weapon 0 and E760 active, same Y and x difference 8, no adjusted-X underflow. Check actual right mask and low nibble inks for every nonempty row, including ink zero; differing empty-row inks are safe. Preserve the left colour stream and both masks, original ordering otherwise. Runtime fallback for incompatible pairs. No change to source state or palette. Bank32 helper 8381 124/127 bytes, compatibility checker 9FC2 55/62, old worker 512/512, wide 897/897, fire 194/194; build checks cross-entry addresses and non-overlap. Extra per-object dispatch and VRAM read cost must be profiled in crowded scenes.

## Executed tests

- test_lance_pair.py seven synthetic actual-worker cases PASS: compatible, differing ink, transparent right, nonadjacent, different Y, X wrap, other weapon. Initial fixture failure came from SP=F000 overlapping left ink stream, fixed to original DFEF; not a game bug.
- test_projectile_scanline.py: GNG08B 58 publications/216 cells/423 blocked cell-rows; GNG08C 56/212/291, 68 cells in right halves. No missing masks or visible-ink mismatches. Compare 38 publications with identical source projectile lists, 172 cells, 336 -> 228 estimated blocked rows (32.1% decrease). Single complete three-cell shot: 74 -> 0 estimated blocked rows across 23/20 publications respectively. This is a geometric SAT admission model, not an actual screen-pixel or physical V9938 proof.
- test_projectile_reference.py: original Gearsystem keyboard replay, first press alignment MSX tick8. 30/30 baseline, 29/29 candidate exact pre-SAT projectile lists on matched sampled ticks through initial 80 SMS frames. Rightward trajectory only in this reference comparison; openMSX renderer replay also exercises leftward shots. No assertion of exhaustive projectile lifecycle or all weapons.
- verify.py PASS 113 IRQ/2s, 19 extra VBlanks/18s; spells.py six casts PASS 31/31/61/55/94/181; test_spell_effect_cells 24/24 PASS, test_charge_flash six normal/six flash PASS; host opacity 3 tests PASS; synthetic V9938 opacity 128 pixels PASS; synthetic spell renderer PASS.
- check_sat16.py extended to count both halves, syntax checked; long legacy route not run because matching SMS reference files have not been regenerated in current DevEnv (old reference.sh uses SMS Plus GX). Use Gearsystem reference before claiming full route validation.

## Reproduction

From repository root, activate DevEnv and set OPENMSX_USER_DATA, run:
```sh
D=games/GhoulsNGhosts/msx2/tests
python "$D/test_lance_pair.py"
python "$D/test_projectile_scanline.py" "$BASE" "$CANDIDATE" "$EVIDENCE"
python "$D/test_projectile_reference.py" "$SMS" "$EVIDENCE/projectiles-0.txt" "$EVIDENCE/projectiles-1.txt"
```
Only private ROMs and traces outside Git.

## Next

Concurrent shots still exceed 8 slots per scanline; do not lower Arthur's fidelity or prioritize shots over Arthur arbitrarily. Qualify other weapons and natural trajectories/impact/lifetime; investigate lossless compaction or optional bitmap path only if timing, sprite priorities, background restore and R18/CE integrity are verified. Next actor work plants/skeleton, then GNG10/11. Source behavior remains authoritative. See [framework contract](../../docs/FRAMEWORK_SPRITE_PRESENTATION.md).
