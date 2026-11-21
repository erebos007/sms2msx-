# Penguin Land SMS Level 01 — original map attributes recovered (2026-11-21)

## Provenance and limits

ROM: user-supplied `Penguin Land (USA, Europe).sms`, 131072 bytes, SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`, checked locally.

Archive in Project Library: `/SMS2MSX/PenguinLand/CHECKPOINT_v10_2026-11-12.zip` (12310633 bytes). Nested `PenguinLand_SMS_full_levels_v1.zip` contains `PenguinLand_SMS_full_levels_v1/level_01/tilemap_32x110_le.bin` and `map_codes_16x55.txt`. Nested `PenguinLand_Level1_V9938_runtime_assets_v1.zip` contains compact conversion and its manifest. All data remain outside Git.

Source-derived **offline reconstructed** SMS 32×110 name-table image: 7040 bytes, SHA-256 `084bfb7393ef44785f1469590df3fa534d9616040ad5ca5aaf4d4986b233784e`; the compact V9938 32×110 map: 7040 bytes, SHA-256 `d2c42c1a8ca595fd1dbf66aaf72714dcd61b1db9d5e721995ca0c42fa12d32c7`. Both hashes checked directly. Compact manifest's `source_map_sha256` matches exactly. The 12,310,633-byte checkpoint was re-opened from the project's Library and its nested bytes independently inspected.

The nested full-level manifest states that each original level record contains a 16×55 grid of packed nibble codes (440 bytes), each macrocell expanding into four SMS name-table words (2×2). Crucial limit: code 0 has a runtime `LD A,R & 0Fh` selector with multiple variants, while the archived static map uses a seeded visual approximation; this reconstructed image is NOT a live SMS VDP snapshot. For nonzero classes identified below, the map expansion and source-code class grouping are deterministic within this asset set.

## Verified Level 01 class histogram

`(name_table_word >> 8) & 0xF0`, i.e. precisely the masked high byte inspected by the ROM's terrain reader `0744h`:

| Class | Original cells | SMS motif IDs | Macrocells |
|---|---:|---|---:|
| 00 | 1720 | 256; 304..319 | 430 |
| 20 | 1620 | 260..263 | 405 |
| 40 | 52 | 264..267 | 13 |
| 60 | 72 | 268..271 | 18 |
| 70 | 12 | 268..271 with priority bit | 3 |
| 80 | 4 | 272..275 | 1 |
| A0 | 4 | 276..279 | 1 |
| C0 | 32 | 280..283 | 8 |
| E0 | 4 | 320..323 | 1 |
| **TOTAL** | **3520** | | **880** |

`90` and `B0` are absent in this **particular offline reconstruction**, though byte-verified original Z80 code explicitly tests these values in some gameplay branches. Absence in this map does not make those code paths dead: dynamic VRAM updates, actor states and other levels remain possible.

## New exact macrocell-code-to-attribute mapping

The 55 rows × 16 hex code map has a uniform attribute class within **every** 2×2 SMS tile macrocell. Each of the 880 macrocell positions was checked.

| Original packed code | Class returned by 0744h before special E0 handling | Instances |
|---|---|---:|
| 0 | 00 | 424 |
| 1 | 20 | 405 |
| 2 | 40 | 13 |
| 3 | 60 | 18 |
| 4 | 80 | 1 |
| 5 | A0 | 1 |
| 6 | C0 | 8 |
| 7 | E0 | 1 |
| 8 | 00 | 2 |
| 9 | 70 | 3 |
| A | 00 | 4 |

Note: this is a **static class lookup**, not yet a passability/diggability rule. Code 0 has nondeterministic visual selection in the original; the archived reconstructed map is an approximation at these positions. No codes B..F occur in the 31 archived level records, per historical manifest, but this report only checks Level 01.

## Graphic priority is NOT a general collision flag

The compact MSX2 tilemap has 3508 cells with upper nibble 0 and exactly 12 with nibble 1. Its manifest explicitly says `bit12 priority retained; H/V flip resolved offline`. Those 12 cells are three 2×2 blocks of original code **9**, at upper-left coordinates (14,14), (26,46), and (12,86); all retain priority bit 12, and each uses compact patterns 9..12.

The **original SMS source map** contains a much richer class distribution (00,20,40,60,70,80,A0,C0,E0). The compact MSX2 output has deliberately lost high-bit flags other than priority, thus cannot supply the original collision-class semantics by itself.

This **clarifies/qualifies** the earlier `TERRAIN_CALLSITE_AUDIT_2026-11-21.md`: its deduction of lossy projection is valid, but the compact map's 12 nonzero upper nibbles are the preserved *hardware priority bit*, **not** 12 original collision-class annotations. The full original-like class layer is present in the archived `tilemap_32x110_le.bin`.

## Implications for the MSX2 implementation

The original level record is already 16×55 **one nibble per macrocell**. Thus a **440-byte immutable source macrocode grid** plus a small code→class decoder is sufficient for the initial *static* 32×110 class map, with one class shared across each 2×2 cells. This is more RAM-efficient than the previously suggested 1760-byte packed 4-bit per-cell plane and can serve as the initial logical layer. However terrain mutations MUST be represented with an explicit dynamic overlay or compatible mutable grid. The `0744h` E0/C19C side effect still requires game-state-sensitive querying; class lookup alone is insufficient.

This is an **implementation design inference**, not an instruction to Agent A to change the runtime immediately. Original SMS tiles are stored/displayed with graphics separate from the class interpretation; the port should not accidentally infer logical solidity from the post-conversion V9938 pattern index.

## Reproducibility

New verifier `tools/re/penguinland/verify_level01_sms_classes.py` checks ROM SHA, both map SHA values, nested manifest provenance, exact histogram and exact macrocell-code classes, and confirms priority count 12. Example:

```sh
python3 tools/re/penguinland/verify_level01_sms_classes.py \
  '/private/Penguin Land (USA, Europe).sms' \
  '/private/CHECKPOINT_v10_2026-11-12.zip'
```

The independent local analysis returned PASS for all class counts, source compact hash equivalence, exact 11 macrocode mappings and 12 priority bits. No source ROM or extracted map data committed. No GitHub Action.

## Next task

Trace the original SMS tile-class predicates: `0744h` and `078Ah/07CBh` probes; gameplay comparisons to `B0`, `C0`, `E0`, `90`, `40`; actor state paths at `0D52h`, `11D8h`, `1547h`, `16DAh`. Deliver a per-actor action matrix (solid/overlap, dig, pass, break, trigger), each outcome paired with Z80 branch logic and at least one dynamic original-ROM test. Until this is established, do NOT label the above classes as physical collision outcomes.

**Confidence:** high for exact archived bytes, macrocell mapping and conversion losses; medium for exact live level initialization because code-zero substitutions and other VRAM updates are not replayed; unknown for per-class player/egg physics.
