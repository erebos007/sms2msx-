# Agent A — Penguin Land MSX2: first interactive egg vertical slice

Date: 2026-11-23 | Agent A | Scope: gameplay (not just ROM2/module diagnostics)

## Goal and observed result

From an ordinary, **unfixtured** Level01 MSX2 ROM boot, the player can walk/jump to a source-verified class20 block and use a **physical MSX keyboard CTRL (Button2)** to initiate the H24→H23 mutation. The existing WORLD/PNT engine sends 2×2 tile edits to V9938 VRAM, while a separately updated egg actor uses H08/H25/H28 source-gated terrain and actor checks to enter state13. The egg has a second, visible SAT sprite and subsequently falls with a clearly **provisional** actor-specific contact rule. The initial egg image is also provisional; this is a **playable slice**, not a complete/fidelity-validated game.

The real user input, unfixtured player travel, ROM content, PNT and actor transition are run together inside the same existing `games/PenguinLand/runtime/level01_playable.c` entrypoint. No new VDP renderer or standalone ROM2 game was created. The egg does **not** subscribe to Button2 events or to a blanket `class=00` notification. Every state12 tick independently applies the H28 conditions to the current logical WORLD.

## Architecture changes

- New `egg_preview.{c,h}` in bank4, enabled only by `SMS2MSX_EGG_PLAYABLE=1` **together with** `SMS2MSX_B2_LIVE=1` and the verified private SMS ROM path. Egg starts at source H28 location X 103.25, Y80, state12. It uses the existing H08 prefilter, H25 pair of class probes and H28 actor-pool guard.
- Three temporary SMS actor slots are certified as inactive **only for the current reduced MSX2 preview engine**, where these actors are not instantiated. This does **not** claim equivalence to a full original-game actor pool; future enemy/temporary actor integration must replace that certificate with authoritative 0BEE overlap checks.
- New SAT entry index1, enabled, shares the original Sprite Mode2 SAT packing and color-streaming routines. Appended one provisional 16×16 egg pattern (32 bytes); the player still uses provisional artwork. No SAT or PNT engine rewrite.
- When state13 is entered, the preview uses gravity one pixel per three actor ticks, checking logical classes near the egg's feet to stop at the next terrain obstacle. This is **not original SMS state13 motion**; collision predicates are actor-specific and no class has been promoted to universal solid/passable status.
- `playable_sat.{c,h}` and `playable_gameplay.{c,h}` move existing gameplay/SAT work to bank4 for the live-Button2 builds. This preserves the fixed bank under its **unmodified limit 0x5F00**; default ROM without feature flags still compiles byte-identically to the archived baseline.

## Evidence: real end-to-end emulator runs

Environment: locally reconstructed source checkout based on the user-supplied PR25 ZIP (SHA source lineage acknowledged) plus later feature archives; original ROM `Penguin Land (USA, Europe).sms`, 131072 B, SHA256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`. `z88dk 2.5`, `openMSX 22.0`, C-BIOS_MSX2_64K V9938 and 64KiB RAM, 128KiB VRAM. The local emulator fallback loaded an older bundled C-BIOS set from `openmsx-22.0/share/systemroms/cbios-old` (main SHA1 `210ed...`, logo `146b...`, sub `5708...`), with only local machine SHA entries adjusted: canonical main/profile C-BIOS hashes need independent rerun by C. Original game ROM not published in GitHub.

Command: `SMS2MSX_ORIGINAL_SMS_ROM=/private/original.sms OPENMSX_BIN=... OPENMSX_SYSTEM_DATA=... OPENMSX_USER_DATA=... sh tests/openmsx/validate_penguinland_egg_playable.sh`

Actual command run on local workspace: **EXIT 0, four replay scenarios** (ASCII8/ASCII16 × action/control), with no actor teleportation and no artificial VRAM changes. Test uses `LEFT`, `LEFT+SPACE`, `LEFT`, then an actual MSX CTRL matrix press; control movie is identical except without CTRL.

| Check | ASCII8 action | ASCII8 control | ASCII16 action | ASCII16 control |
|---|---:|---:|---:|---:|
| Boot marker D800 | C7 | C7 | C7 | C7 |
| Two actors packed in SAT | 2 | 2 | 2 | 2 |
| Player X/Y after route | 126/80 | 126/80 | 126/80 | 126/80 |
| Real Button2 edges | 1 | 0 | 1 | 0 |
| H24 accepted | 1 | 0 | 1 | 0 |
| H23 phases | 6 | 0 | 6 | 0 |
| PNT VRAM 814C/814D/816C/816D | 25,26,27,28 | 1,2,3,4 | 25,26,27,28 | 1,2,3,4 |
| Egg state | **13h** | **12h** | **13h** | **12h** |
| Egg world Y | **103** | 80 | **103** | 80 |
| Last H28 decision | ENTER13 | STAY | ENTER13 | STAY |
| PNT scheduler errors sampled | 0 | 0 | 0 | 0 |

`set throttle on` and `set speed 100` before screenshot fixes completely black accelerated captures. Four actual framebuffer screenshots included in the private delivery archive. The rendered image demonstrates both sprites and the changed blocks; captions do not imply original graphics fidelity.

**Output ROMs, exactly 131072 bytes each:**

- ASCII8 SHA256 `f650fa5ae60a4f218566d35b95837c30c68abf94da724dce20872368f245a82b`; fixed CODE end `0x5E9D`.
- ASCII16 SHA256 `76820ab658232d2dd3af39de74bc117528be9de164517d1da714fcd76ecca2f2`; fixed CODE end `0x5E7E`.
- Bank4 `CODE_4_size = 0x33BC` = 13244 bytes, below 16384 bytes. Bank3 graphics code `CODE_3_size=0x0210`, RODATA counted separately.

## Non-regression and limitations

- No-feature default compiled on the reconstructed workspace with exact historical baseline SHA256 ASCII8 `cffd773d361035fc1b3e88f6814d6e2b911d4a1e495b4c96cdcfe2279c3afe57` and head `0x5D45` (PASS). The ASCII16 default should be rebuilt again in a fresh checkout; not claimed here.
- Live-Button2 without egg also compiled under the same fixed limit (ASCII8/ASCII16) and real CTRL→six-phase PNT update was observed on ASCII8; no assertion of byte-identical live-B2 ROM after bank placement change.
- Actor visual sprites and state13 gravity remain **provisional**, enemy/Cameel actor slots and authentic egg collision geometry/physics are absent; no full game objective, level completion, sound, Cameel or machine-hardware replay.
- Current base used a historical source ZIP plus validated intermediate source archives, not an exact new Git checkout. C should build the PR head from scratch on the pinned DevLab and verify that no newer GitHub changes to unrelated dependencies alter the result.
- No GitHub Action, no ROM source, BIOS, emulator save-state or private user movie committed. Generated playable output ROMs are distributed to the user only as private conversation attachments, not published in the repository.

## Next concrete slice

1. C to review the ROM-based four-scenario evidence, branch size and default non-regression.
2. Replace temporary egg sprite graphics with converted original SMS egg resources, still within SCREEN4/SAT mode2.
3. Implement source-verified egg state13 motion and 0BEE actor collisions; maintain full loop with same H28 actor-pool contract.
4. Add score/goal and first Cameel behavior, preserving actionable gameplay artifacts at each stage.