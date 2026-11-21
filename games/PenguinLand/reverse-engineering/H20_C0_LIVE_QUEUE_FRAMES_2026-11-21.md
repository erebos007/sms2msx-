# H20 — Dynamic original-SMS C0 queue: full C0→60→00 and nine-frame scroll stall

2026-11-21 | Agent B | Issues #3/#4 | Original ROM running in Gearsystem 3.9.25. **The starting VRAM C0 macrocell was injected for controlled reachability, not reached by natural Level01 input.** Agent C reviews/merges.

## Authenticity and intervention

- User-provided private ROM `Penguin Land (USA, Europe).sms`, size 131072, SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- Reused original START01 replay up to 1497, player C400 state02, egg C440 state12 (X184/Y80), original RAM and ROM intact.
- In emulator, set the upper class nibble of the **four visible VRAM name words** at 3AACh/3AAEh/3AECh/3AEEh to C0h; previous pattern number/other attribute bits preserved. No runtime CPU hooks, artificial controller inputs, RAM actor reposition, new ROM, GitHub Actions or network emulator runs.
- Thereafter, stepping Gearsystem original SMS Z80 and VDP with **no controller input** produces H07's C0 egg-gated event. The first queue entry at C186h contains `86 01 AC 7A`: original byte destination 3AACh with SMS write flag bit14 (7AACh). Event active by frame1498.

## Exact observed original-code lifecycle

| Frame | First C186 2-byte tag/timer | Four targeted SMS name words | Class | Meaning |
|---:|---|---|---|---|
| 1497 | `00 00` | C104 C105 C106 C107 | C0 | Controlled initial tile |
| **1498** | `86 01` | C104 C105 C106 C107 | C0 | Event enqueued; no rewrite yet |
| **1499** | `85 10` | **6120 6121 6122 6123** | **60** | First actual animation rewrite |
| **1515** | `84 10` | 6124 6125 6126 6127 | 60 | Second phase |
| **1531** | `83 10` | 6128 6129 612A 612B | 60 | Third phase |
| **1547** | `82 10` | **012C 012D 012E 012F** | **00** | First empty-class phase |
| **1572** | `81 10` | **0130 0131 0132 0133** | **00** | Final phase after scroll delay |
| **1588** | `00 00` | 0130 0131 0132 0133 | 00 | Slot freed, no final write |

The phase ticks at effective service counts **1,17,33,49,65** and slot releases at 81 exactly corroborate H06's static schedule, provided the scrolling skips are counted correctly.

## Scroll pauses are real

At frames **1559..1567 inclusive** `C15A=1`. The tag/timer stays **82 04** throughout; normal `3581h` queue service is bypassed for **nine displayed frames** by the scrolling ISR branch. At 1568, scroll is zero; at 1569 timer decrements to `82 03`, and the final phase occurs at **1572** (rather than no-scroll 1563). The queue entry clears at **1588** (rather than no-scroll 1579): exactly **nine extra displayed frames**. This is direct Gearsystem original-ROM RAM/VDP observation, not just arithmetic extrapolation.

## Verification

`python3 tools/re/penguinland/verify_h20_c0_live.py private_h20_capture.json` checks source SHA tag, exact ROM-produced four-word phases, queue entries, nine consecutive C15A pauses and expected timestamp shifts; executed locally **PASS**. Private dynamic trace JSON SHA-256: `1390b1a69be242b2c45ac2bb8a974a06592a618cfaa34dbdb7adfc24adbf8107`. Derived PASS summary SHA-256 `23ae5d5bb3ace2358af33fef027f41e40008a2d9fcc6be970e6931294ced0c5b`. No original ROM or RAM state binary committed.

## Status and remaining user priorities

- **H18 / PR #27:** instrumented 80→90→80 (32 serviced, 41 elapsed w/9 scroll pauses) and A0→B0→A0 (32 serviced/elapsed), with player/egg state transitions, validated independently.
- **H19 / PR #28:** instrumented class40 actor24 64 ticks, source state25 restores class40 immediately after one-frame class00 stage; **H12's permanent clearing claim must be corrected for this exercised path**.
- **H20 (this PR):** instrumented C0→60→00 five-slot queue lifecycle and nine skipped ISR services validated end-to-end.
- **NOT YET DONE:** natural player route to original unique Level01 80/A0 macrocells (11,36) and (9,36), natural class40/C0 contact, and three unmodified-gameplay contact vectors with before/after positions and collision response. These remain active P0 work. The captured early-return and state-changing instructions alone do not justify universal solid/passable classification; do not replace Agent A's entire solidity map with guesses.

## Agent A handoff

Use H18/H19/H20 only as source-faithful, *conditional* action/timer models with independent WORLD-class and VRAM/PNT dirty changes. **Do not infer a universal class→solid bool.** Queue/service counters are **not inherently equal to displayed frame counts** when C15A is active. Keep actor/terrain/sprite transitions separate. Agent C integrates after review; B does not merge or launch Actions.

**Confidence HIGH:** actual SMS CPU/VRAM writes, queue phases, ISR pause and measured frame timing in instrumented state. **UNKNOWN:** natural level reachability and contact physics in unmodified play.
