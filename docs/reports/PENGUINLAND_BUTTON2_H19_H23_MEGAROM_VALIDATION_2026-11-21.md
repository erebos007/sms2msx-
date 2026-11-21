# Agent A — Button 2 H19/H23: source-corrected terrain + dual MegaROM acceptance

Date: 2026-11-21 | Agent A | PR #31 (review by Agent C) | Issues #3/#4

## Source-derived facts (B, merged into main)

H19 **observed under Gearsystem instrumentation**: class40 at an injected 2×2 target, original SMS actor states 23→24→25, class sequence 40→60→00→40 at frame boundaries 1497/1499/1562/1563, with the conditional state25 code02 restoration (ROM 1A1F..1A68) and actor slot release. This supersedes H12's incorrect permanent-removal interpretation. It is **not yet proof** of the same outcome at every class40 coordinate in the unmodified game; writer PC for class60 remains undetermined. Original H19 trace/VRAM capture belongs to B and was not replayed by A in this work.

H23 **original no-injection Chimera gameplay replay**, input Button2 from frame2808, player state02→04, branch `0F42h` C292 latch. Observed class20 2×2 original name-table block at `3A98/3A9A/3AD8/3ADA` changes:

| Frame boundary | Class | Original four name words | Model phase |
|---|---|---|---|
| 2808 | 20 | 2104 2105 2106 2107 | initial |
| 2811 | 60 | 611C 611D 611E 611F | 1 |
| 2823 | 60 | 6120 6121 6122 6123 | 2 |
| 2835 | 60 | 6124 6125 6126 6127 | 3 |
| 2847 | 60 | 6128 6129 612A 612B | 4 |
| 2859 | 00 | 012C 012D 012E 012F | 5 |
| 2871 | 00 | 0130 0131 0132 0133 | 6 |

The H23 12-frame interval is proven for the **recorded SMS scene**, not as a general wall-clock guarantee. `C292` clears with final phase; class00 remains at frame2900. The concurrent egg state12→13 transition at frame2859 is observed but causality is unproven. H23 is explicitly **not** the independent egg C0 animation.

Original SMS ROM identity: 131072 bytes, SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`; verified again locally. Original ROM is never committed. The prior H10–H14 analyzers all pass on this same original ROM. Original H19/H23 private Gearsystem captures were **not** present locally in this Agent A run; their reported evidence is attributed to B's merged H19/H23 documents.

## Implementation / default guard

- `button2_terrain.h/.c`: H19 actor23 setup, state24 64 service count, first-active-service class60, terminal class00, then conditional `pl_b2_restore_actor40` with explicit `source_state25_gate`. Only on verified gate does it write class40 and free the actor. No automatic unconditional restore; actor remains in state25 otherwise. Two independent H11 overlays `80→90→80` and `A0→B0→A0` retain their 32 serviced tick count.
- Separate `pl_b2_request_natural20`, independent latch and six-stage timeline at effective calls 3/15/27/39/51/63 (following the observed no-injection H23 phase gaps in a simulated uninterrupted service). Final class00 remains after the sixth stage. The real caller must verify Button2 edge, state02, original class20 and geometry before requesting it. This **is not** substituted with the C0 queue.
- `terrain_mutation_world.c` uses a separate 3520-byte SMS logical class grid and existing WORLD/PNT dirty queue. **No universal class-to-solid boolean** has been added; actor state-specific collision gates remain unresolved.
- New source-ROM-hash-gated 110-pattern SCREEN4 atlas: retains initial 90 and C0's 16, appends four actual SMS patterns `0x11C..0x11F` for H23 phase1; later H23 graphics reuse 90–105 and 25–28. H19 intermediate class60 descriptor `6100×4` maps to compact tile ID0, class00 descriptor `0130..0133` maps 25–28, restoration `4108..0B` maps 5–8. Extra 79 pixel samples are approximated by G3's two-colors-per-line policy.
- `SMS2MSX_B2_DIAGNOSTIC=1` requires source ROM and `SMS2MSX_C0_DIAGNOSTIC=1`. The synthetic test moves camera to top WORLD row43, verifies initial class20 at WORLD(4,50) and class40 at (10,66), then applies both state machines through actual PNT scheduler **only outside an in-flight transaction**. Class20 WORLD(4,50) is a verified initial class20 cell **but is not asserted to be the original H23 source cell at SMS VRAM 3A98**. The diagnostic's explicit gates/actor restoration are simulated, not original player collision logic. The normal build does not read new controls, perform the camera sweep, or apply these mutations.

## Tests executed by A (not inferred)

Host: `SMS2MSX_ORIGINAL_SMS_ROM=... sh tests/validate_button2_terrain_local.sh`: PASS both strict GCC C99/UBSan/bounds tests (H19/H23 state machines and WORLD/PNT with actual scheduler/ring recovery); original ROM Level01/graphics three-anchor cross-check 3/3; H10–H14 verifier scripts 5/5. `zcc +msx -c -DPL_MUTABLE_BANKED` for `button2_terrain.c` and `terrain_mutation_world.c`: PASS; objects generated.

`sh tests/openmsx/validate_penguinland_b2_h19_h23.sh`: **EXIT=0 PASS**, both 131072-byte ROMs, z88dk 2.5, openMSX 22.0, profile C-BIOS_MSX2_64K (64KiB RAM, V9938 128KiB VRAM). Compiler's fixed code end and ROM SHA256:

| Mapper | Fixed code end | ROM SHA-256 |
|---|---|---|
| ASCII8 | `5EF0h` (<`5F00h`) | `b2ca6d152ec03a1d10d4abcc6997286913064cbcf1c2736e396b4dbc21e2a4d1` |
| ASCII16 | `5ED1h` (<`5F00h`) | `20b0afd67fbdbe7e70904a8947a219d544b30183dcef946e513bb0af34977f2a` |

Bank3 z88dk object sections after generating the authentic H23 extension: `RODATA_3=5799`, `CODE_3=528`, **6327/8192 bytes**; 1865 nominal spare (full 128KiB linker passed). The staged G3 pattern/color section is 880 bytes, source class record 440 bytes. Graphics G3 data repeated in three VRAM pattern/color regions from one immutable cartridge copy.

Emulator after 30 simulated seconds, both mappers identical:

- `D800h=C7h` game marker; `D80Ah/D80Bh=0` VBlank overruns; `D80Dh=0` scheduler errors; top WORLD row=43; VDP `R#23=88` (344 modulo256).
- C0 legacy diagnostic retained: marker `D814h=A5h`, five phases, final C0 class00.
- H23 diagnostic: six changes, final class `00h`, visual top-left ID25; VRAM PNT at `0x8244/45/8264/65` = **25,26,27,28**.
- H19 diagnostic: three changes (class60, class00, conditional class40), final class `40h`, visual top-left ID5; VRAM PNT at `0x804A/4B/806A/6B` = **5,6,7,8**; completion marker D822h=1.

**Non-regression**: original PR #25 full script `sh tests/openmsx/validate_penguinland_pr25.sh`, executed with `SMS2MSX_B2_DIAGNOSTIC=0`: **EXIT=0**, both ASCII8 and ASCII16 variants with and without the old C0 diagnostic. Baseline no-diagnostic stays scroll0, no C0 effect; C0-only diagnostic scroll27, five C0 phases, correct PNT; no scheduler failure/VDP overrun in sampled windows. Thus the changes do not displace the established video backend or alter default gameplay in this tested window. Pixel-identical full-game replay is **not** established.

## Remaining original-game fidelity work

The live SMS Button2->state/geometry guards 0EB2–0F2A, actor overlap response in state25, original egg 12→13 contact cause, and natural reachability of H19 class40 still need B's dynamic/byte evidence and an original input film replay comparison. The H19/H23 ROM-level tests are **synthetic diagnostics only** and cannot claim the same Button2 input effects occur naturally on MSX2. The old player solidity heuristic `tile_id >4` remains provisional in normal runtime; it was NOT replaced by a guessed global SMS class truth table.

No GitHub Action was triggered. PR review and merge remain the coordinator's responsibility.
## Final binary-identical default build regression

After passing the PR25 runtime test, independently built the **fully default** path (neither `SMS2MSX_ORIGINAL_SMS_ROM`, `SMS2MSX_C0_DIAGNOSTIC`, nor `SMS2MSX_B2_DIAGNOSTIC` set): ASCII8 and ASCII16 compiled successfully, heads `5D45h`/`5D26h`. Final SHA-256:

- ASCII8 `cffd773d361035fc1b3e88f6814d6e2b911d4a1e495b4c96cdcfe2279c3afe57`
- ASCII16 `df92664402ee15bdb5d72639b88cc365d7b443205e8e5a5d9cd65c50ace39b38`

Both checksums **exactly match** the independently archived PR25 `default-no-original-assets-build.log`. This establishes byte-identical default build output for this reconstructed source baseline, stronger than the sampled PR25 runtime non-regression alone. The new feature's entire test and synthetic camera code is compile-time opt-in; its original trigger is still not implemented.
