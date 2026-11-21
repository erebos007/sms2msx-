# Penguin Land SMS — terrain attribute reader: verified ROM evidence (2026-11-21)

## Input and independent local verification

User-provided ZIP `Penguin Land (USA_ Europe).zip` contains one entry, `Penguin Land (USA, Europe).sms` (131072 bytes, ZIP CRC32 F97E9875). Uncompressed ROM SHA-256 independently computed in this session: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`, matching historical research. SMS header at physical `0x7FF0` begins ASCII `TMR SEGA`.

All documented CPU addresses below are in fixed ROM bank 0 (0x0000..0x3FFF), so CPU address == physical ROM offset in this case. Original 128KiB SMS ROM is not committed.

Local verifier: `tools/re/penguinland/verify_terrain_static.py /private/path/to/'Penguin Land (USA, Europe).sms'`. **Observed local result: PASS (8/8 checks)**: 5 byte signatures, ROM size, exact SHA-256, and exactly 20 raw literal `CALL 0744h` occurrences. This is a static, byte-level proof and does not constitute an emulator collision experiment.

## Source-derived terrain data path

The `0766h` helper computes a **VRAM name-table address** in the SMS 0x3800 base area, using B as an X coordinate, C as Y and `C15Bh` as vertical scroll. It quantizes to 8-pixel cells: X uses `(B & F8h) >> 2`, Y combines the scrolled coordinate with `&F8h` and multiplies by 8, thereby producing the 32-tile-row × two-byte layout. The wrap correction adds 0x20 to the adjusted Y if required. Exact arithmetic must account for Z80 8-bit carry/wrap and the `C15Bh` scroll mode; avoid substituting a generic unscrolled row-major map formula.

The `0744h` caller returns zero for Y >= C0h, otherwise calls `0766h`, increments the VRAM address by one, then calls `04F9h`, which programs VDP port `BFh` and reads the byte from port `BEh`. The byte read is the **high byte of the two-byte SMS name-table entry**, not its low-byte graphic-pattern index. It applies `AND F0h` (high nibble/class and attribute bits). If the result is `E0h`, `0744h` writes it to `C2A6h`; when `C19Ch` is nonzero it then returns zero instead of E0h. For other values it returns the masked byte directly.

Pseudocode (describes the confirmed conditional/data flow, not a semantic collision rule):

```text
read_terrain_attr(x=B, y=C):
    if y >= 0xC0: return 0
    vdp_addr = sms_scrolled_name_address_0766(B,C,C15B)
    class = VDP_READ(vdp_addr + 1) & 0xF0
    if class == 0xE0:
        C2A6 = class
        if C19C != 0: return 0
    return class
```

The game contains **20 literal `CALL 0744h` byte occurrences**. Some may occur in non-executed or data areas; these are raw-pattern sites, not 20 dynamically verified callsites. Full list is in the verifier output.

## Discriminating direct gameplay use

At `0D44h` the player-related state path calls `07A6h`, combines the two resulting bytes at `C281h/C282h` with OR, then applies `AND E0h` before a conditional branch. If it continues, it calls `0744h` and explicitly compares the masked result against `B0h`. This is **evidence of terrain-class-dependent control flow**, not evidence that B0 is universally solid or breakable.

At `1547h` the secondary/egg-related state path calls `0744h`, applies `AND F0h`, and compares with `C0h`. On matching C0h it sets `C2A2h=1`, transforms HL with `AND BCh` and writes `C2A3h`; prior research documented the timed animation queue consumer `3528h`. This is **a C0-gated tile animation/event path**, not yet proof that the tile is destroyed or is a specific graphic class.

At `0755h`, the E0h check is independent and affected by `C19Ch`. The game therefore has distinct handling for at least `B0h`, `C0h`, and `E0h` in terrain queries, but an exhaustive semantic classification **cannot** be inferred from these comparisons alone.

## Consequences for MSX2

The current `level01_playable.c` classification `tile_id>4` is intentionally provisional. It is **not equivalent** to the SMS reader because the original queries high-byte name-table attributes and can vary behavior with game state `C19Ch`. MSX2 SCREEN4 visual tile IDs need a source-derived mapping to original SMS attribute classes, likely retained as a logical collision layer; a purely graphical ID table is insufficient until its equivalence is proven.

Do not alter the production runtime on this evidence alone. The first handoff to Agent A should be: (a) the high-byte attribute lookup pipeline; (b) confirmed contexts B0/C0/E0; (c) an explicit warning against substituting these values as a global solidity table.

## Next discriminating research

1. Decode every *reachable* `0744h` callsite and the `07A6h` combined probes. Trace the meaning of mask `E0h` and all branches before assigning collision labels.
2. Identify where original level-map high-byte attributes are generated and written to VRAM; use the existing level 1 extractor and traces. Separate tile pattern, palette and priority/flip bits from the gameplay class.
3. Construct test vectors from three real first-level contacts (ordinary floor, B0-gated case, C0-gated case), recording control inputs, actor coordinates C400/C440, actual VDP entry and state changes. Check E0 with both values of C19C where safe to observe.
4. Implement a class-to-behavior map only after static and dynamic evidence agree. Keep unknown tile classes explicit rather than silently labelling them solid.

**Confidence:** high for verified ROM bytes and Z80 data flow; medium for interpreting B0/C0 as gameplay tile categories; **not yet established** for precise solidity, breakage rules or egg-only passages. No GitHub Actions, no emulator experiments, no runtime changes.
