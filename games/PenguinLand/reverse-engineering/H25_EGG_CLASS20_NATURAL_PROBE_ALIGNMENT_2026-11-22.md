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

## Additional original Z80 proof: empty terrain route 15EEh→1613h

Further fixed-bank disassembly after the report was first published verifies the **exact conditional route** from `1532h JP Z,15EEh`:

```asm
15EE  DD 21 C0 C4   LD IX,C4C0h
15F2  06 03         LD B,03h
15F4  DD 7E 01      LD A,(IX+01h)
15F7  B7            OR A
15F8  28 06         JR Z,1600h      ; inactive slot: skip actor overlap
15FA  CD EE 0B      CALL 0BEEh      ; test against egg, return carry on overlap
15FD  DA 5E 15      JP C,155Eh      ; overlap aborts falling/state change
1600  11 40 00      LD DE,0040h
1603  DD 19         ADD IX,DE       ; next actor record
1605  10 ED         DJNZ 15F4h     ; three slots C4C0/C500/C540
1607  FD 6E 07      LD L,(IY+07h)  ; egg X fraction
160A  FD 7E 08      LD A,(IY+08h)  ; egg X integer
160D  D6 08         SUB 08h
160F  67            LD H,A
1610  22 8C C2      LD (C28Ch),HL
1613  FD 36 01 13   LD (IY+01h),13h
```

Thus the source **does** establish that the paired 07A6 result becoming zero enters an actor-pool collision gate and, **if no active slot overlaps**, writes egg state13 at 1613h. The natural replay shows spatially matching probes and the state12→13 transition on the same frame; whether the CPU specifically executed `JP Z 15EE` and passed all three `0BEE` tests on frame2859 still awaits PC trace. This is a stronger conditional mechanism, not a newly completed emulator test. In particular do not omit the actor-pool overlap check when implementing the transition.

Validation of this supplementary source span against the user-supplied ROM: exact bytes `15EE..1617` verified locally. The no-mutation counterfactual and live C15B/C281/C282 collection remain outstanding.

## Emulator checkpoint optimization (actual MCP smoke test)

Gearsystem 3.9.25 local headless MCP `tools/list` returns `save_state {}` and `load_state {}`. **Real original-ROM emulator smoke test performed**: run 2 frames, read entire `get_z80_status`, `save_state` returns `{"slot":1,"success":true}`; step one frame (BC register changed); `load_state` returns `{"slot":1,"success":true}`; all Z80 status fields after load matched the pre-save snapshot **exactly**. Dedicated reproducible `tools/re/penguinland/smoke_h25_mcp_save_load.py` added. This is a valid **short-boot checkpoint test**, not the pending frame2858 counterfactual and not proof of persistent save-state files across processes.

Future frame2858 procedure: run user START01 Chimera ONCE, keep the same Gearsystem MCP session open, `save_state` at frame2858, continue normally to frame2859 and capture C441 plus four name words; `load_state`, modify *only* the 2x2 class bytes to hold 60 through one frame and resume; compare C281/C282, PC 1532/15EE/1613, egg C441 and C15B. Never claim the counterfactual completed until both branches are actually run.
