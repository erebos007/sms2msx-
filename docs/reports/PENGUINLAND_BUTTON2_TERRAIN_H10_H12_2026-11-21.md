> **Correctif H19/H23 (2026-11-21) :** la suppression permanente de classe40 décrite ci-dessous est infirmée par H19 dans le scénario instrumenté : `40→60→00→40`, restauration conditionnelle à l'état25 puis libération de l'acteur. H23 valide séparément la destruction naturelle de classe20 `20→60→00` en six phases. Voir `PENGUINLAND_BUTTON2_H19_H23_MEGAROM_VALIDATION_2026-11-21.md` pour l'implémentation, les tests MegaROM et les limites de portée.

# Agent A — Button 2 source-grounded terrain mutations H10/H11/H12 (2026-11-21)

## Baseline and purpose

`main` already incorporates PR #25 (C0→60→00 graphics/WORLD/PNT acceptance). A remaining gameplay gap is the *distinct* original player Button-2 path. B's merged H09-H14 establish separate, code-proven mechanisms. This patch adds **a standalone reusable service-state kernel and a generic WORLD/PNT 2×2 mutation adapter** rather than conflating Button 2 with the egg's C0 event.

## Static source evidence actually checked

Original privately supplied SMS ROM `Penguin Land (USA, Europe).sms`, 131072 bytes, SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`, was physically opened and hashed in this session. Five repository scripts executed locally and **all PASS**:

- `verify_h10_button2_actions.py`: correct masked dispatch destinations `20→0F42h`, `40→0F57h`, `60→0F6Ch RET`, `80→0F8Eh`; generated descriptors 0Ch→90h and 0Dh→B0h.
- `verify_h11_overlay_lifetime.py`: temporary `80→90→80`, `A0→B0→A0`, restore at 32nd **effective service invocation**.
- `verify_h12_button2_class40_actor.py`: 3 actor slots, source state `23→24→25`, class 40→00 at the 64th **state24 service** (after setup), not on Button2 press.
- `verify_h13_class_90_b0.py`: original class80 at macro (11,36) [WORLD top-left (22,72)], A0 at (9,36) [(18,72)], plus state-specific actor guards. Original Level01 record also contains class40 at (5,33) [(10,66)] (ROM nibble directly checked).
- `verify_h14_state_dispatch.py`: player probe at `1234h` is state **05h**, not 04h.

These are static ROM and synthetic-verifier evidence, **not original SMS dynamic gameplay traces**.

## Implementation

New `button2_terrain.h/.c` models **two independent singleton 32-service overlays** and **three actor slots**. Request API accepts **only an already verified source branch/gate** and a mapped 2×2 WORLD macrocell; it does not guess Button-2 proximity or actor-state inputs. A class80 or classA0 request immediately returns a class90 or classB0 write. Each overlay restores its own original class on its 32nd serviced tick, independently of actor ticks. A class40 request allocates actor state23, subsequently transitions to state24/timer64 on actor service, and emits class00 only when the timer expires. The state25 actor slot remains occupied; retirement is **external and explicit** because its full lifecycle is not yet reconstructed. No sprite, sound, overlap response or universal collision behavior is invented.

New `terrain_mutation_world.h/.c` writes arbitrary *original SMS high-nibble classes* to a separate mutable logical 32×110 plane and stages **the independently supplied visual IDs** via the existing `pl_pnt_dirty_edit` queue. It validates 2×2 alignment and bounds before changing any world cells, reports queued/nonresident/recovery states, and delegates actual VDP updates to the established PNT scheduler. The caller must not invoke it while the scheduler has a prepared in-flight transaction. Bank-4 ABI enabled by `PL_MUTABLE_BANKED`, with no modification to the SCREEN4 renderer or C0 engine.

For initial 80/90 or A0/B0 overlays, descriptor words differ in attribute high bits while pattern IDs remain the same; this MSX2 class-plane mutation can therefore retain the existing four visual IDs. Original SMS priority semantics (bit12) cannot automatically be reproduced by MSX2 tile IDs. The eventual 40→00 visual replacement must use source-derived code0 graphical variants; the test uses a known existing variant (25,26,27,28) without asserting the original PRNG selection.

## Executed local validation

- GCC `-std=c99 -Wall -Wextra -Werror -fsanitize=undefined,bounds -fno-sanitize-recover=all`: **PASS** `test_button2_terrain.c` (edge admission, overlays 32, three actor slots, setup + 64 effective ticks, pool exhaustion, paused services, state25 lifecycle).
- Same GCC and **existing** `pnt_dirty_queue`, `pnt_frame_scheduler`, `pnt_ring_recovery`, `world_collision`: **PASS** `test_button2_world.c`: real source-derived Level01 anchors, 80/90 and A0/B0 transitions, 40→00 delayed mutation, PNT physical ring comparison and WORLD-only edits for nonresident cells. 24 WORLD revisions and no queue leftovers.
- Test script `tests/validate_button2_terrain_local.sh` runs both host tests; with `SMS2MSX_ORIGINAL_SMS_ROM` set, additionally runs all five source hash-gated B verifiers.
- Compiled binary hashes are local, not reproducible source hashes: `test_button2_terrain` `c5d7cf4a93b4e324aa422e6de88a922800b48da5ac5de9a71b772927ee43d8e4` (initial version); no claim of z88dk compilation or openMSX test for these **new** modules yet. Exact source SHA256 may be recalculated from repository files.

## Integration gate for the next gameplay slice

1. Port the original 0EB2..0F2A Button-2 **intervening position/state gates** and the source class query with `C15Bh`/WORLD mapping. Do not call `pl_b2_request` merely on a button edge.
2. Wire event writes through `pl_terrain_world_set2x2`, ensuring no active PNT transaction, then map the actual Level01 source descriptor graphics to existing MSX2 atlas.
3. Integrate 32/64 serviced-tick scheduling with game-mode pauses (not arbitrary wall-clock frames), and original actor/sprite animation where proven.
4. Link both ASCII8/ASCII16 MegaROMs and validate under openMSX, including WORLD tiles, rendered PNT and input replay. These tests are **not yet performed** for this patch.
5. Keep the PR as **Draft** until ROM-level validation; Agent C owns review/merge. No GitHub Actions or original ROM bytes published.

## Independent asset-identity cross-check

`tests/test_button2_level01_anchors.py` independently checks the original ROM SHA, the 440-byte level record SHA, the compact source MSX2 tilemap SHA, the original macrocode descriptor classes and the **actual four converted visual tile IDs** for the three Level01 anchors (80h at 22,72; A0h at 18,72; 40h at 10,66). Executed on the user-supplied original ROM: **3/3 PASS**. This script is called by the local validator when `SMS2MSX_ORIGINAL_SMS_ROM` is present. The compact tilemap is read from the already committed source `.zip.b64` and no proprietary binary is committed.