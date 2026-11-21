# H10 — Correct Button-2 class dispatch addresses and original tile mutations

Date: 2026-11-21 | Agent B | Issues #3 and #4 | **Supersedes the H09 table of four JR destinations.** Agent C owns PR validation and integration. No commits to MSX2 runtime.

## Provenance

Original private ROM `Penguin Land (USA, Europe).sms`, 131072 bytes, SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`, reopened and verified directly in this session. Fixed-bank CPU addresses are physical offsets. Test is a local byte-signature and control-flow verification; **no original SMS emulator trace**.

## Important H09 correction: JR relative targets off by one

At 0F31h..0F40h the Z80 executes four class comparisons `CP immediate; JR Z, displacement`. The JR displacement is measured from **PC after the two-byte JR instruction**. H09 erroneously called the targets 0F41/0F56/0F6B/0F8D. Exact ROM recomputation gives:

| Masked class at 0F2F (`AND E0h`) | JR opcode+offset | Correct destination | What that branch does |
|---|---|---|---|
| 20h | 0F33: `28 0D` | **0F42h** | C292 gate, C290:91=BC, DD03=87, shared player state 04 |
| 40h | 0F37: `28 1E` | **0F57h** | call 0C49 actor allocation; if available store IX+25=C, IX+26=B, actor state=23h, DD03=89, shared player state 04 |
| 60h | 0F3B: `28 2F` | **0F6Ch** | **RET** (no further action in this arm) |
| 80h | 0F3F: `28 4D` | **0F8Eh** | check C28D mode, actor/geometry and C29C; if accepted write template 0Ch and set state 04 |

The 0F6Dh instruction is **not** the 60h handler: it starts the special A0h handler reached by the earlier `0EC7: CP A0h; JP Z,0F6Dh`. This is a critical correction to H09. Class comparisons are masked and therefore classes 30h,50h,70h,90h share these dispatch values where reached (subject to earlier guards); this is not a global passability truth table.

## Direct terrain mutations from original ROM

### A0h special path, 0F6Dh

- `C29D != 0` → RET.
- `DEC HL; LD (C2A0h),HL`: records name-entry byte address immediately before the high-attribute read.
- `D=H | 40h; E=L; A=0Dh; CALL 237Dh`: direct VDP name-table write of 2×2 macrocell descriptor code `0Dh`.
- `C29D=20h`, `C29B=0`, `C29A=0`, then common `0FC4h` sets player state `04h`.

ROM descriptor table `242Bh + 2*0Dh = 2445h` contains pointer `249Fh`, where words are **B114h B115h B116h B117h**, i.e. four `B0h` classes. The **masked A0h test also matches B0h** at this point, so additional state C29D controls repeat entry.

### 80h path, 0F8Eh

- `(C28D+2)&0Ch != 0` → RET.
- Calls `0C1Ch` using `IX=C440h` and a modified name-table coordinate; returns if carry clear (geometry gate; exact gameplay interpretation still open).
- `C29C != 0` → RET.
- `C29C=20h`, `C29E:9F=BC` and `D=B|40h,E=C,A=0Ch; CALL 237Dh`, then common `0FC4h` sets player state `04h` and resets velocity and X subpixel values.

Descriptor index `0Ch` at pointer table `2443h` yields pointer `2497h`, whose four name words are **9110h 9111h 9112h 9113h**: class `90h`. This replaces the queried 2×2 name words **on the selected guarded path**, not necessarily on every Button-2 press. Whether later handlers restore them is a separate question.

### 20h and 40h paths

- 20h at `0F42h` is a one-shot gate controlled by C292; it sets C292=1, records BC in C290/91, DD03=87, and continues through the state-04 setup.
- 40h at `0F57h` uses `0C49h` to find an unoccupied actor slot among C4C0h/C500h/C540h. It sets `(IX+25h)=C, (IX+26h)=B, (IX+1h)=23h`, DD03=89, and continues to state 04. Do not call this 'brick breakage' without actor-state 23h tracing.

## Why this resolves apparent static-map anomalies

Initial Level01 class map has neither 90h nor B0h (H01). Yet H02 contains explicit tests for B0h and 90h. **These classes are manufactured by the Button-2 branches**, as directly proven by descriptor words and writer `237Dh`. They are not dead comparisons. This is original ROM code/data evidence; their live frequency and what the player perceives still require an emulated contact trace.

## Test

Run `python3 tools/re/penguinland/verify_h10_button2_actions.py /path/to/original.sms`. The script rechecks original ROM SHA/length, recomputes signed JR displacement targets from the instruction bytes, verifies the A0h unconditional JP, exact bytes of branch handlers, descriptor pointers and all four resulting words' high-nibble classes. The equivalent local analysis on the uploaded ROM returned **PASS**. It needs no emulator or GitHub Actions and contains no proprietary ROM content.

## Consequence for Agent A and Agent C

- **Agent C:** H10 must explicitly supersede the *wrong jump target addresses* and *incorrect 60h action attribution* of H09 (PR #16, now integrated). Keep review history, avoid editing past evidence silently.
- **Agent A:** This is now a per-branch source-grounded action table for Button 2, not a universal physics/collision policy. 80h creates 90h and A0h creates B0h in a 2×2 VDP name block; both require additional gates. 40h allocates a state-23h actor. 20h changes gameplay flags. 60h branch returns immediately. Reuse existing mutable WORLD/PNT pipeline rather than inferring action from converted graphic IDs.
- Outstanding: identify lifetime of 90h/B0h overlays, state 23 actor behavior, and actual original-ROM input/test vectors (Issue #4); connect collision outcomes to player and egg (Issue #3).

**Confidence:** HIGH static opcode, absolute/relative addresses, name-word data; MEDIUM meaning of state flags; UNKNOWN dynamic timings and contact sequence.
