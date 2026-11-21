# H04 — 07CBh / 07E5h actual terrain probes and actor-specific velocity stop

Date: 2026-11-21 | Agent B | Issues #3/#4 | **Dependent on H03 correction, PR #7**.
This report does not extend or merge PR #7. Proposed as a stacked change for independent review.

## Finding / correction

The 2026-11-19 reports `CAMEEL_COORDINATE_GATE_07E5`, `CAMEEL_COORDINATE_CALLERS` and `COORDINATE_CALLER_STATE_CONTEXT_1234_162B` treated `0744h` as an arithmetic Y clamp, calling `07E5h` a 'Y-only' helper and describing the B register prepared by the caller `13F2h..1407h` as unused. **This is incorrect.** H03 establishes that `0744h` calls `0766h` for Y<C0h to calculate a **VRAM name-table address using B=X and C=Y**, then reads the name-entry high byte with `04F9h` and returns `&F0h`. Thus the B value at the `1408h: CALL 07E5h` path is live through `0744h`, even though `07E5h` does not directly reference B in its own opcodes.

## Exact probe geometry from verified earlier ROM signatures

The historical signatures for `07CBh..07FCh` appear in `CAMEEL_COORDINATE_GATE_07E5_2026-11-19.md`, and `0744h..0765h` in `tools/re/penguinland/verify_terrain_static.py`. All addresses are fixed-bank CPU=physical ROM offsets.

- `07CBh`: subtype `IY+00h` indexes ROM `0828h`. Recorded bytes subtype 0=`FAh` (-6), 1=`F7h` (-9), 2=`3Eh` (+62).
- `07DDh: RLA` takes sign of horizontal velocity high byte `IY+10h`. Signed table offset is retained for negative high byte; negated for nonnegative. `07E3h..07E4h`: B=X+selected offset (mod 256).
- `07E5h: DEC C`; `07E6h: CALL 0744h`: **first sample at (B,Y-1)** stored in `C281h`; `07F2h: CALL 0744h`: **second sample at (B,Y-13)** stored in `C282h`. A on return is `C281 OR C282`, and `C283h` receives the first query's HL.
- `1408h: CALL 07E5h` enters the same tail, with **B provided by its caller**. Therefore both terrain reads remain X-dependent. The exact formula forming B in `13F2h..1407h` has not been independently decoded this pass.
- `07A6h` (H03) instead reads two horizontal samples `(X-5,Y)` and `(X+5,Y)`; `078Eh` is a prefix with possible Y-16 and an early return. Do not combine these distinct entry contracts.

## State-specific predicates relevant for Agent A

The prior exact signed-ROM control-flow report `COORDINATE_CALLER_STATE_CONTEXT_1234_162B_2026-11-19.md` identifies:

| Handler | Actor | Terrain samples | Tested value | Proven state effect |
|---|---|---|---|---|
| `122Ch` state `04h`; call `1234h` | C400 player; subtype 0 | (X±6,Y-1) and (X±6,Y-13) using `07CBh` | **C281 & E0h** only | If nonzero: `CALL 0AD9h` zeros horizontal velocity `IY+0F/+10` |
| `162Bh` state `13h` | C440 secondary/egg; subtype 1 | (X±9,Y-1) and (X±9,Y-13) | **(C281 OR C282) & E0h** | If nonzero: `CALL 0AD9h` zeros horizontal velocity |
| `1408h` in secondary actor state `12h` | C440 | (caller-B,Y-1) and (caller-B,Y-13) | **(C281 OR C282) & E0h** | Branch depends on terrain; earlier `1400h..142Ch` report links alternative branches to player→egg velocity transfer versus velocity clear; exact branch outcomes should be independently checked |

These predicates are **partial actor/state-specific stop conditions**, NOT a full physics or solidity table. Mask `E0h` includes attribute classes such as 20/40/60/80/A0/C0/E0 (while some classes with bit 4 can become ambiguous); `0744h` can return zero for E0 under C19C. Real 8x8 cell lookup, row scrolling, and mutations must be accounted for.

## Deterministic synthetic vectors (not original-ROM gameplay)

Run `python3 tools/re/penguinland/test_h04_probe_model.py` with Python 3. It injects class values at probe coordinates and tests seven groups:

1. `07A6h` X=40,Y=70: classes (35,70)=20h and (45,70)=40h -> C281=20h, C282=40h, OR=60h.
2. Player `07CBh` X=100,Y=80, subtype=0, vel_high=00h: probe X=106; (106,79)=20h, (106,67)=00 -> state-04 stop predicate true.
3. Secondary `07CBh` X=100,Y=80, subtype=1, vel_high=80h: probe X=91; (91,79)=00h, (91,67)=40h -> secondary OR stop true, first-sample-only predicate false.
4. `07E5h` B=77,Y=100: (77,99)=00h and (77,87)=60h -> combined class 60h.
5. E0 returned by VDP with C19C=1: sample suppressed to zero, C2A6 still records E0h.
6. Y=C0h: zero, no VDP query.
7. Player subtype 0 negative velocity: offset FAh=-6, x=94 instead of 106.

**Observed local test result:** PASS 7 synthetic vector groups in Python 3 (current sandbox). Local SHA-256 of test file: `b014942a9467946506c89cf11c9c5f699586d660d185adce5fe902871782da53`. This tests our source-derived model, **not** the original ROM, Gearsystem or a physical SMS.

## Next original-ROM test

Require private ROM matching SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`. In Gearsystem: breakpoint `07E6h` and `07F2h` with register B,C and VRAM readback; capture caller PC (1234h, 162Bh, 1408h), IY fields, actor 8.8 positions, name high bytes, and before/after velocity word at +0F/+10. Choose a class only at the second probe to distinguish state 04 from 13. For 1408, record B entering 07E5 to resolve the caller's X calculation. Then capture class C0 path `1547h` and terrain word before/after; animation is insufficient evidence for physical tile changes.

**Confidence:** HIGH in original ROM byte-derived register flow and state-specific stop logic as *previously verified static evidence*; MEDIUM in actor subtype identity; UNKNOWN for dynamic reachability, real collision response and brick mutation. No original-ROM rehash, no SMS emulation, no GitHub Actions, no runtime changes. Coordinator should review H03 first.
