# H28 — P0 closed: original SMS frame2859 egg class20→00 causal counterfactual

Agent B | 2026-11-22 | Issue #4 | **Actual original Z80/VDP Gearsystem experiment: normal vs controlled, from identical 2858 checkpoint**. Agent C reviews/merges.

## Identity and methodology

- User's original Penguin Land SMS 128KiB ROM SHA-256: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- User Chimera 3020-frame START01 movie SHA-256: `ccfc9f63a3fb85e156c19f01dd16f224dd2b9c8dd295bb5e8d0e41c99b617ac2`.
- Gearsystem 3.9.25 local headless MCP and locally extracted original SDL3/sndio dependencies. Replayed exact input-only movie once to **frame boundary 2858**, then saved state with `save_state_file` at `/mnt/data/replay_env/h28_2858_original.gs`; `save_state_file success=true`; 202125 bytes, SHA-256 `7369d0aa27738807cebcbaaf79febc5139d0a8d9c88bf92f5a9eb63ba0cb51a6`.
- This checkpoint is a **private emulator save state containing game state** and is not committed or distributed. `load_state_file` from a new Gearsystem MCP process restored exact actor RAM, Z80 PC and VRAM. No original ROM edits.
- Natural baseline at **2858**: `PC=00D4h`, egg `C441=12h`, X=103 integer (actual 8.8 `6740h` from H25), Y=80; player state02; `C15B=00h`, `C292=01h`; four name words `3A98=6128h,3A9A=6129h,3AD8=612Ah,3ADA=612Bh`.
- **Normal continuation frame2859**: original code writes `012Ch 012Dh 012Eh 012Fh` (class00 2×2) and egg becomes **state13h**. Source H23 had established this in a separate natural full replay.

## Intervention precise point

Reload checkpoint. Set CPU execution breakpoint **`PC=1525h`** (egg state12 terrain probe entry), step one frame: synchronous stepping reports `frames_executed=0,success=false` due to expected breakpoint. CPU stopped **at 1525**, egg still **state12**, and importantly **the original terrain writer had already finished the class60→00 rewrite**: VRAM `3A98=012Ch,3A9A=012Dh,3AD8=012Eh,3ADA=012Fh`. Thus we intervened **after the genuine original tile mutation but before the egg collision read**.

Change only two **VRAM name-table high attribute bytes**, preserving low pattern byte, VRAM 2×2 lower row, actor RAM, CPU flags and program:
- at high attribute address **3A99h**, write `01h→61h`;
- at high attribute address **3A9Bh**, write `01h→61h`.

Target first-row name words therefore become `612Ch 612Dh` (class60), while second row remains `012Eh 012Fh` (class00). No timer injection, no player/egg reposition and no ROM patch. Remove breakpoint and resume; resulting egg state stays **12h** after the next completed frame; control words remain `612Ch 612Dh`. Normal same-state continuation was **13h** at 2859. This proves class readout causally gates the **immediate** state12→13 transition in this first-level situation.

## Z80 instruction-by-instruction causal mechanism at PC=1532h

A second run from the **same saved 2858 checkpoint** used a breakpoint at `1532h`, immediately after `CALL 07A6h; AND E0h`, and executed the conditional `JP Z,15EEh` by `debug_step_into` in both branches.

| Variant | PC before JP | AF after paired terrain query | Z flag | PC after JP | Interpretation |
|---|---|---|---|---|---|
| **Normal, zero class** | 1532h | **0054h** (A=00, F=54h) | **set** | **15EEh** | taken: progress to actor overlap gate and state13 handler |
| **Controlled class60** | 1532h | **6034h** (A=60, F=34h) | **clear** | **1535h** | not taken: no entry to state13 path |

The controlled experiment first trapped at `1525h`, rewrote only high class bytes, then trapped at `1532h` following original `07A6h` code. Both readbacks and both CPU branches are captured; this is **direct runtime proof**, not just the spatial-temporal inference of H25.

Original ROM disassembly `15EEh`: three actor records `C4C0h/C500h/C540h` are tested; if an active actor overlaps, `CALL 0BEEh` returns carry and aborts to `155Eh`; otherwise the path reaches `1613h: LD (IY+01h),13h`. The experiment proves **the zero-class gate is necessary for the observed immediate transition**, not that it is sufficient in every actor configuration.

## Data provenance and independent validation

Private local evidence:
- `/mnt/data/replay_env/h28_counterfactual_2859.json` SHA-256 `9c697be0adc2c6c81bbf531dfb7a8644448673f6f7ee1093f3d400d2684af910`.
- `/mnt/data/replay_env/h28_z80_branch_1532.json` SHA-256 `2b931529a0c738a65fb6832b52aec9573694a1c33ff08db0cd5efac1678315d6`.
- Capture/checkpoint tool logs `h28_counterfactual.log`, `h28_reload.log`, `h28_z80_branch.log`; first replay to checkpoint reports an **expected** breakpoint interruption misclassified by initial script and the second invocation uses saved state successfully. Include this in notes; do not claim the first variant completed on that initial attempt.
- User media and source ROM kept private. No binary checkpoint committed.
- Repro verifier `tools/re/penguinland/verify_h28_egg_counterfactual.py` asserts original ROM hash and source instruction bytes, checkpoint 2858 state/VRAM, exact pre-egg baseline and controlled class bytes, result egg12, the two AF/Z and taken/not-taken branches at 1532. Executed locally **PASS** against the real captures.

## Delivery for Agent A

**P0 formerly open is now proven for this natural movie event:** After a genuine Button2 class20 2×2 terrain destruction (H23), when the egg state12 paired `07A6h` probes see **class00 at both probe positions** and no temporary actor collision blocks the route, the original SMS can transition `12h→13h`. The paired 60 retention counterfactual leaves state12 and changes the exact `1532h JP Z` branch. Preserve actor overlap gate and world/VRAM sync; do not generalize all classes as universally solid/passable.

**P1 remains OPEN:** naturally reach class40/80/A0 and capture original CPU entry 0F57/0F8E/0F6D; measure C15B/IY+21 on the *second* 3020-frame Chimera scenario at PC0EB2. H26 already measured both 00 on first 1497-frame scenario, not second. Further checkpoint-reuse experiment recommended near movie frame2808.

**Confidence VERY HIGH** on local single-frame causality with two interventions on original-emulator state; limited to this actor state and contact geometry. No GitHub Actions, merge, ROM publication or modifications to Agent A runtime.
