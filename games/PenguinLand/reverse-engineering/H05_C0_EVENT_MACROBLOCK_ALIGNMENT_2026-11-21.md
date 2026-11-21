# H05 — C0 event destination aligns SMS 2×2 name-table macrocells

Date: 2026-11-21 | Agent B | Issue #4 | STATIC GEOMETRY ONLY

## Source and scope
H02's checked-in original-ROM signatures at fixed-bank 1547h establish a C0 class comparison, followed by C2A2=1 and the sequence `LD A,L; AND BCh; LD L,A; LD (C2A3),HL`. H03 describes 0744h calling 0766h, calculating VRAM name-table address. Original ROM SHA-256 per existing checked source reports: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`. **No private original ROM was accessible to rehash in this session.** This result is an independent mathematical check applied to those previously recorded signatures.

## Precise result
SMS name table: base 3800h, 32 columns × 32 rows, 2 bytes per word. The byte address for tile (column,row) is `3800h + row*40h + column*2`. Given HL as the selected name-word address, `L &= BCh` removes low-address bits 0, 1, and 6. Because each row consumes 40h bytes, bit 6 is the odd-row selector; bit 1 is the odd-column selector, while bit 0 selects low/high byte. Therefore the destination groups each source word into the upper-left tile of a 2×2 block:

```text
C2A3 = (HL & FF00h) | ((HL & 00FFh) & 00BCh)
     = name_addr(column & ~1, row & ~1)
```

For a block base, the four two-byte name words begin at offsets `0, +2, +40h, +42h`. The mask by itself does **not** specify whether those words are overwritten, what new words are written, or at what times.

## Reproducible synthetic check
`python3 tools/re/penguinland/test_h05_sms_macroblock_alignment.py` enumerates all 1024 32×32 name-table tile addresses, checks 2×2 alignment for each, validates 256 unique bases with exactly four source cells per base and the four offsets at block corners.

**Executed locally on 2026-11-21: PASS — 1024 name words collapse to 256 distinct 2×2 macroblock bases.** SHA-256 of script: `bc08073aa2f2a48a932f822dd0d057d0309476c4c2c842efa5f653d380a64602`. This check uses no proprietary assets. It is not a Gearsystem, original-ROM, VRAM trace, or hardware test.

## Current evidence vs unknowns
- HIGH: address-bit meaning and the 2×2 alignment for a normal SMS name-table address; static writer `1550h..155Bh` from earlier byte signatures.
- HIGH: previous static path `3528h` consumes pending `C2A2` and passes `C2A3` toward the five-slot timed VRAM animation system.
- NOT PROVEN: whether `C0` means breakable brick; whether a tile is permanently mutated; the exact input/Button 2 precondition; whether name-word bits 12..15 change; timing relative to C0 event; other writers; active scroll effects.

## Discriminating original SMS test
With original-ROM hash gate: break at 1547h, 1550h, 3528h, 353Bh, 3581h and 238Dh; record (frame, PC, input C113/C114, IY actor state and X/Y, HL, C2A2, C2A3, C15A, five records C186..C199, full 2×2 name words at target base+0/+2/+40h/+42h) before event, after insertion, per animation service, and after completion. Distinguish changed graphic patterns from changed high-nibble class; replay from a fixed save state. If `C15A!=0`, record ISR branch because 3581h can be skipped. Compare logical class query `0744h` before/after in the same actor/state. No mutation should be asserted from visuals alone.

## Integration guidance
For Agent A: event target is demonstrably at macrocell granularity, but this is *not yet* authorization to mutate WORLD or the class plane on class C0. Keep target/event information separate from confirmed persistent tile changes. Do not modify the MSX2 runtime based only on this report.

Coordinator: H05 narrows the C0 event to an aligned 2×2 name-table destination; static arithmetic PASS, original gameplay semantics unresolved. Review independently of the already merged H03/H04, no Actions.
