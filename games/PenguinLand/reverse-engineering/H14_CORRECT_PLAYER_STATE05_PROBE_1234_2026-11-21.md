# H14 — Correction: 1234h player stop-gate belongs to state 05h, not 04h

2026-11-21 | Agent B | Issue #3 | Corrects **H04 / PR #9** and the prior report `COORDINATE_CALLER_STATE_CONTEXT_1234_162B_2026-11-19.md`. Agent C handles PR review/integration.

## ROM proof

Original user-supplied `Penguin Land (USA, Europe).sms`: 131072 bytes; SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`, recalculated locally. Source Z80 state dispatch at `0B44h` uses table `1B5Ch + 2*state` (already established in `tools/validate_penguinland_sms.py`).

Exact original fixed-bank table values:

| Actor state | Table entry address | Handler |
|---|---|---|
| 04h | 1B64h | **1202h** |
| 05h | 1B66h | **122Ch** |
| 13h | 1B82h | **162Bh** |

Original opcode bytes of the **state-05** handler at `122Ch`: `3A 14 C1 CB 67 C2 62 0E` (`LD A,(C114); BIT 4,A; JP NZ,0E62`). At `1234h` it calls `07CBh`, loads `A=(C281h)`, masks E0h, and conditionally calls `0AD9h`, clearing horizontal velocity. It then integrates movement and invokes actor-pair check against C440h. The state-13 secondary actor path at `162Bh` still tests `(C281 OR C282)&E0h` and is unchanged.

Thus the **probe geometry and C281-only predicate reported by H04 remain supported**, but assigning the caller to state 04h is demonstrably incorrect. The correct assignment is **player state 05h**. This is not merely cosmetic: an implementation that hooks this gate to state 04h alone would skip it when original game executes state 05h.

## Downstream integration warning

- `games/PenguinLand/reverse-engineering/COORDINATE_CALLER_STATE_CONTEXT_1234_162B_2026-11-19.md` contains the mistaken state 04h label.
- H04 `H04_TERRAIN_PROBES_07CB_07E5_2026-11-21.md` and PR #9 repeat the state 04h label.
- Agent A PR #12 (`Agent A: model H03/H04 actor terrain probe geometry`) cites H04; check whether its API assigns the predicate to state 04h. That PR is pending/under review. No changes are made here to Agent A's code.
- H10/H11/H12 terrain mutation reports are unaffected; this fixes the caller-state mapping only.

## Reproduction
`python3 tools/re/penguinland/verify_h14_state_dispatch.py private_original.sms` verifies SHA, three dispatch table entries and exact branch/predicate opcode spans for `122Ch/1234h` and `162Bh`. Executed locally: **PASS**. This is an original ROM static proof, not a dynamic emulator observation. Original ROM bytes are not published.

Confidence **HIGH** for dispatch and corrected state mapping. No GitHub Action, no MSX2 runtime edits or merges.
