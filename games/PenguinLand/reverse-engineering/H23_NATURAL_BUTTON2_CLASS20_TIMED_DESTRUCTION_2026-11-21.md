# H23 — Natural original-SMS Button2 class20 destroys 2×2 block: exact 12-frame phases and egg transition

Date 2026-11-21 | Agent B | Issues #3/#4 | **No-injection gameplay result**. Agent C reviews/merges.

## Reproducible source and distinction from earlier injected probes

The user's new 3020-input-row `Penguin Land (USA, Europe)_START01.chimeraProject`, SHA-256 `ccfc9f63a3fb85e156c19f01dd16f224dd2b9c8dd295bb5e8d0e41c99b617ac2`, was replayed in Gearsystem 3.9.25 through frame2900 using the user-supplied original SMS ROM (size 131072, SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`). User-supplied SDL3 and sndio libraries run locally. **No ROM, Z80 RAM, actor state, or VRAM was patched.** This is an original-contact validation, unlike H18–H21.

Input log: Button 2 pressed at movie frame2808, held 31 frames, released at 2839. Independent breakpoint replay (H22 PR #32) stopped on original PC=0F42, A=20h, IY=C400, BC=3A98; this branch sets C292 and target C290. This continuation directly reads the **actual four SMS VRAM name words** 3A98h,3A9Ah,3AD8h,3ADAh at **every frame boundary 2808..2900**, together with C292, C290, C29C/C29D and actor states.

## Exact witnessed frames (four 16-bit name words in VRAM)

| Boundary frame | Four original name words | Class high nibble | C292 | Player C401 | Egg C441 |
|---:|---|---|---:|---:|---:|
| 2808 before input | 2104 2105 2106 2107 | 20 | 0 | 02 | 12 |
| 2809 after 1 frame | 2104 2105 2106 2107 | 20 | **1** | **04** | 12 |
| **2811** | **611C 611D 611E 611F** | **60** | 1 | 04 | 12 |
| **2823** | 6120 6121 6122 6123 | 60 | 1 | 04 | 12 |
| **2835** | 6124 6125 6126 6127 | 60 | 1 | 04 | 12 |
| **2847** | 6128 6129 612A 612B | 60 | 1 | 04 | 12 |
| **2859** | **012C 012D 012E 012F** | **00** | 1 | 02 | **13** |
| **2871** | 0130 0131 0132 0133 | 00 | **0** | 02 | 13 |
| 2900 | 0130 0131 0132 0133 | 00 | 0 | 02 | 12 |

**All phase changes occur exactly 12 emulated frame transitions apart**. The first name rewrite is three boundaries after the input frame (frame2808→2811), or two boundaries after C292 was set (2809→2811). The final variant and C292 clear at 2871, 63 frames from input; no return of class20 through frame2900. At all sampled boundaries C29C/C29D remain zero, so this is **not** one of the reversible 90/B0 timer pathways.

The player leaves state04 at **2849** (long before the class00 phase at 2859). The egg enters state13 at **2859** and returns to state12 at **2876**. These are *observed state transitions* during the same no-injection replay; do not assert that the class20 mutation *causes* the egg transition until the actual Z80 collision path is breakpoint-traced. At frame2809 player world X=120/Y=80, while egg is in state12.

## Mechanism and implications

- This is an authenticated **natural** example of original SMS Button2 class20 interaction with C290/C292-controlled **2×2 name table mutation 20→60→00**. Unlike C0's independent queued event described in H20, this is the player action initiated at PC=0F42.
- This proof is at the **VRAM name-table layer**. A changed name word also affects the result of original VDP collision query `0744h`, but a direct re-query of these exact cells and post-clear contact response still remain to be tested. Avoid extrapolating to every class20 cell or calling the class universally solid.
- At frame2900 the block retains class00 despite other scrolling updates. This corroborates that the final phase is **not immediately restored**, unlike H19's class40 path.
- Source user movie, existing MPEG recordings and the original ROM are kept private. Only descriptive notes and verifier source are committed.

## Validation and proof custody

Capture `movie_3020_class20_perframe.json` SHA-256 `7e79ff42bae82965edea45f3d52640beff1361ad43ae815d80880ca14b4b36d8`. Full 93 consecutive frame-boundary rows covering 2808..2900, 2×2 words, C292/C290, actor states. Source repeat `movie_3020_macro_replay.json` SHA-256 `ee3ddf57e4d1ebe619acf9e34392528c14c15f3c853c23110288c6797de1b6c0`; PC breakpoint repeat `movie_3020_branch_break.json` SHA-256 `8446b91afff0279011c21a498a559345608b108b629b9648c22ff7ced95ac006`. Local `verify_h23_class20_natural.py` on exact capture: **PASS**. The trace stores no private ROM payload.

## Relevance to Agent A and remaining priority order

**Ready for Agent A**: a genuine first-level natural Button2 class20 trigger with exact write target 3A98, five phase transitions, effective 12-frame cadence, 20→60→00 overlay, C292 latch, player state 02→04→02 and separately observed egg state12→13→12. Reuse mutable WORLD/PNT and distinguish from C0 egg queue, class40 temporary state machine and class80/A0 reversible overlays. These mutations change actual class bytes and must update logical occupancy as well as rendering when proven.

**Still P0**:
1. Unmodified route to original unique class80/A0 macrocells (11,36)/(9,36) or independent equivalent natural replay.
2. Trace exact egg state12→13 transition at 2859 / back 2876 and re-query terrain after class20 turns00, to establish collision causal link.
3. Natural class40 actor23/24/25 and C0 egg triggers; E0/C19C and wider per-actor collision matrix.
4. Correlate natural video frames across the 1855 split; source MP4 totals have one-frame difference and should not be considered perfect independently of emulator replay.

**Confidence HIGH**: original no-injection VRAM words, actor state snapshots and phase boundaries. **UNKNOWN**: causal mechanism of egg transition, per-class physical solidity, natural 80/A0 contact reachability. No Actions, merges or runtime changes by B.
