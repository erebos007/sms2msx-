# H06 — C0 event causes real SMS terrain-class replacement (ROM-static proof)

2026-11-21 | Agent B | Issue #4 P0 | original-ROM direct inspection; dynamic gameplay trace still pending.

## Original file verification
User uploaded `Penguin Land (USA, Europe).sms`; locally read size **131072** and SHA-256 **4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310** (matches pinned reference). ROM remains private. Script `tools/re/penguinland/verify_h06_c0_animation.py` verifies ROM size/SHA, nine exact code signatures, ROM pointer tables, all class bytes and the schedule simulation. **Executed locally: PASS**, with no SMS emulator run. Local verification script SHA-256 `0a9774bcf315da085af9ba368ba273fa74b47ecc4807153031a56a427353d740` refers to the original local prototype; committed script is a parameterized equivalent, not claimed byte-identical.

## Producer / queue / consumer (CPU addresses, fixed bank 0)

1. At `1547h`: `CALL 0744h; AND F0h; CP C0h`; equality sets `C2A2h=1`. `LD A,L; AND BCh; LD L,A; LD (C2A3h),HL` aligns the destination to upper-left 2×2 SMS name-table macrocell. The producer executes in a C440 secondary/egg handler, after the earlier `152Ch` two-sided probe and additional filtering. This is an **event predicate**, not proof of the exact controller input that led to it.
2. `3528h`: returns if C2A2=0; otherwise calls `353Bh` then clears C2A2 and C2A3. A queued request can therefore be consumed without implying successful allocation; the source must be monitored at `353Bh`.
3. `353Bh`: converts target high byte `D |= 40h` (VDP write-address bit 14), deduplicates the target across five entries at C186h..C199h, allocates the first empty slot, initializes record `[86h, 01h, destination_low, destination_high_with_write_flag]`. Returns without allocation if all five are occupied.
4. `3581h` processes all five records when called by normal ISR. An active tag (bit 7) invokes `3592h → 359Ch`: decrement timer; if it reaches zero reset to `10h`, decrement tag (86→85→84→83→82→81→80), select row pattern table and write it through `238Dh`. Tag 80h (low nibble zero) instead clears the record.
5. `238Dh` calls `2398h` to write **four bytes** (two little-endian name words), adds `0040h` to destination and writes four more: physically the two rows of the aligned 2×2 cell, at byte offsets 0,+2,+40h,+42h. This is a **direct VDP name-table rewrite**, not an independent effect sprite.
6. `0A30h` is the animation pointer base: phases 5,4,3 index word-data at `0A46h/0A4Eh/0A56h`, all high-byte classes **60h**; phase 2 points to `0A5Eh`, class **00h**. Phase 1 calls `23B7h` which uses `LD A,R; AND 0Fh` and swaps HL to pointer table `24A7h`; its 16 entries select four actual four-word templates at `24C7/24CF/24D7/24DF`, all class **00h**. Therefore the nominal phase-1 entry at 0A66h is not the actual selection for this path.

## Deterministic schedule, conditional on successful insertion and uninterrupted 3581 service

| Effective queue service invocation | New tag | Four replacement words | Name-word class | Meaning |
|---:|---:|---|---|---|
| 1 | 85h | `6120 6121 6122 6123` | **60h** | First physical mutation from C0h |
| 17 | 84h | `6124 6125 6126 6127` | 60h | Animation intermediate |
| 33 | 83h | `6128 6129 612A 612B` | 60h | Animation intermediate |
| 49 | 82h | `012C 012D 012E 012F` | **00h** | First empty/clear-class pattern |
| 65 | 81h | One of four 2×2 templates from 24A7h table | **00h** | Final randomized visual variant |
| 81 | 80h | No write; queue slot cleared | 00h | Animation lifecycle ends |

**Critical timing qualification:** invocation count is **not always elapsed displayed frames**. When C15Ah is active, ISR path `0242h → 2289h → 022Eh` skips `3581h`; the animation timer freezes during those skipped services. Also main-loop enqueue timing relative to ISR is not dynamically established. These counts are deterministic from the timer machine under the stated conditions but remain to be compared to actual gameplay frames.

## Consequences and remaining uncertainties

**Static finding HIGH:** The event does replace the name-table words, including bits 12..15 returned by `0744h`; it physically changes terrain class `C0 → 60 → 00`. This is stronger than a pure sprite or cosmetic overlay. The first 60h write occurs upon the first effective servicing of the allocated record; the 00h write is at service 49. Since the original collision reader queries the same VRAM name table, subsequent collision decisions can observe the new classes unless another writer intervenes.

**Not yet proven:** that C0h is universally a breakable brick; input and exact proximity/state prerequisites for reaching 1547h; whether class 60h blocks a specific actor, collision response during animation, dynamic precedence of other VRAM writers, effects of a full queue, and actual frame delay. The game may logically react to the changed VRAM class but this must be validated on original-ROM runtime traces. No MSX2 runtime implementation is authorized by this proof alone.

## Original-SMS dynamic protocol

Start with verified original ROM and deterministic Level01 save state. Set PC breakpoints `1547,1550,3528,353B,3581,359C,238D` plus VRAM watch of the 2×2 name words at destination `C2A3h` (before alignment write-flag). Capture per frame `C113/C114,C15A,C19C,C2A2/C2A3,C186..C199,C400/C440`, actual four 16-bit name words, and caller states. Validate event → queue insertion → phase 5 write → phase 2 write and timeline across scroll pauses. Include Button 2 controlled versus unpressed replay. Confirm VRAM 60h then 00h and subsequent same-coordinate 0744h returns. Record inputs/state, actual frame numbers and ROM/trace SHA; do not treat synthetic schedule as dynamic timing.

**Agent A:** Can now model a staged terrain-class mutation `C0→60→00` for the **confirmed C0 event path**, with separate graphics updates and a mutable logical overlay; preserve other actor/state-specific unknowns. Defer exact controller semantics and sprite appearance until dynamic contact replay. Reuse existing WORLD dirty/PNT adapter and no alternate rendering pipeline.

**Coordinator:** nine original-ROM signatures, data tables, animation lifecycle and high-byte-class replacement verified locally; the class transition is no longer a mere visual hypothesis. Remaining P0: trigger input/actor conditions and live frame counts. No GitHub Action, no original ROM committed.
