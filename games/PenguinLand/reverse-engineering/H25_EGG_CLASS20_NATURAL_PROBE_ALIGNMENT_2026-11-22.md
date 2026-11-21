# H25 — Natural Level01 egg state12→13 aligned to Button-2 class20 block becoming class00

2026-11-22 | Agent B | Issues #3/#4 | **Cross-check of previously executed natural original-SMS traces H22/H23 and fixed-bank source ROM; no additional Gearsystem runtime test in this milestone.** Agent C handles reviews/merges.

## Source provenance

- Original user-provided SMS ROM: 131072 bytes, SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- User-provided 3020-row Chimera START01: SHA-256 `ccfc9f63a3fb85e156c19f01dd16f224dd2b9c8dd295bb5e8d0e41c99b617ac2`.
- H22 natural replay JSON SHA-256 `ee3ddf57e4d1ebe619acf9e34392528c14c15f3c853c23110288c6797de1b6c0`. H23 framewise VRAM/state trace SHA-256 `7e79ff42bae82965edea45f3d52640beff1361ad43ae815d80880ca14b4b36d8`. Files are private test inputs and are not committed here.

## New contact-level correlation

The secondary actor C440/egg remains at fixed **X=6740h = 103.25 px; Y=5000h = 80 px** in the H22 captures spanning frames 2673, 2808, 2809 and 2900. Source state12 at `1525h` passes egg integer X/Y to paired `07A6h` terrain probes; the probe X positions are **103−5=98** and **103+5=108**, Y=80. Their 8px name-cell columns are **12 (pixel96..103)** and **13 (104..111)**.

H23 verified the *natural*, unmodified Button2 class20 mutation target 2×2 VRAM word addresses **3A98h, 3A9Ah, 3AD8h, 3ADAh**, where 3A98h is name-table row10 column12 and 3A9Ah is row10 column13. Both horizontal egg probes therefore address the **same two first-row name words changed by the player**. The actor Y is the same as the original player Y=80, making the shared row mapping consistent without needing to invent a numeric C15B value. The full C15B register was not captured at the 152Ch call, so this remains cross-source address reconciliation, not a measured egg readback.

At frame 2858, the two first-row name words are `6128h 6129h`, so `(class_left | class_right) & E0h = 60h`. On frame **2859** these become `012Ch 012Dh`, and the OR/mask is now **00h**. At exactly the same frame boundary **C441 changes state 12h→13h**; it returns to state12 at frame 2876.

## ROM branch mechanism to test

Verified original bytes:
- `1525h`: `LD B,(IY+08h); LD C,(IY+06h); PUSH BC; CALL 07A6h; AND E0h; POP BC`.
- `1532h`: `JP Z,15EEh`, conditional on the combined paired terrain result; this branch *becomes eligible* exactly when both probes change from class60 to class00.
- `1613h`: `LD (IY+01h),13h`, an original code path writing actor state13.

The strongest source-supported inference is that **the natural Button2 class20 removal creates zero-class space below/around the egg, enabling its state12→13 transition**. However, this is **NOT YET PROVEN CAUSALITY**: a PC=1532 branch trace and the exact route from 15EEh to 1613h were not captured in H22/H23. A coincident timer or another gate remains a viable alternative. Do not label universal class00 'empty/solid' semantics from this one case.

## Deterministic discriminating protocol

Reuse the precise no-injection Chimera state at boundary **2858** (or save state immediately before phase 2859). Variant A: normal continuation (already H23). Variant B: one-frame reversible **VDP-only intervention** preserving the four name words' class `60h` across boundary2859 (leave original CPU state, egg coordinates and timer untouched), then restore naturally. Place PC breakpoints at `1532h`, `15EEh`, `1613h`, and collect actor state and C281/C282 and both name words before/during/after. If variant B keeps egg state12 while A reaches13, causality is strongly supported; if both reach13, hypothesis is falsified. The variant B result must be labelled **instrumented counterfactual**, not a natural gameplay replay. Verify C15B and exactly which VDP words are read by 0744h via PC=0744h/return trace; do not assume the zero gate is the only cause. Build state snapshots to avoid a full 3020-frame replay for each branch.

## Practical coordination

**Agent A:** This provides a spatially precise, natural first-level interaction vector: player Button2 class20 mutation (H23) and egg two-probe classes switch `60h→00h` on the same frame as egg state12→13. Use as a conditional gameplay regression hypothesis; do not hard-code causality before replay. Existing H24 Button2 geometric gate and H19 restoration are unchanged.

**Remaining P0:** natural contacts class40 at (5,33), 80 at (11,36), A0 at (9,36); dynamic original egg C0, E0/C19C and other player/egg collisions; live C15B and IY+21 at entry 0EB2. An attempt to re-run the 2808 entry breakpoint in this session again timed out *before reaching the breakpoint*, no additional runtime success claimed.

**Verification:** SHA-gated, deterministic offline H25 checker over actual H22/H23 recorded evidence: **PASS** locally. Trace cross-correlation is empirical; the causal interpretation remains **MEDIUM** and target readback is **UNKNOWN** until breakpoint/counterfactual.
