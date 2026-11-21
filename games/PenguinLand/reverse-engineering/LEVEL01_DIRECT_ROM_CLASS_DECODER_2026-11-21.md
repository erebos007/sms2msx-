# Penguin Land SMS — Level 01 class decoder directly validated against source ROM

**Date:** 2026-11-21. **Research branch:** `research/penguinland-sms-re`. **Target:** verified, independently reproducible bridge from original ROM to original terrain attributes, without relying on derived MSX2 graphics.

## 1. Source chain verified

- Original SMS ROM: 131072 bytes; SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`; checked locally against the user-supplied ROM.
- Fixed-bank CPU pointer table: `20E9h`, 32 little-endian entries. Selecting `C10Bh=1` gives pointer `8000h` from bytes at `20EBh`.
- With Sega ROM bank 4 mapped in slot `8000h-BFFFh`, that pointer resolves to **physical ROM `0x10000`**.
- Level 01 record exactly 440 bytes at `0x10000..0x101B7`; SHA-256 `7b0a0e0323f1ff81e612e87e988dceb85b3bb96c93473377ebfdb6d22659b99f`.
- Split every record byte into high nibble, then low nibble: exactly **55 rows × 16 macrocell codes = 880 macrocells**, matching *all 55 lines byte-for-byte* in the older source reconstruction `map_codes_16x55.txt`.
- Fixed-bank descriptor-pointer table: `242Bh + 2*code`; each pointer addresses **four 16-bit SMS name-table words** (one 2×2 macrocell).
- For every code present in level 01, the four template words have a common `(word >> 8) & F0h` terrain attribute. Original ROM bytes therefore independently reproduce the mapping in `LEVEL01_ORIGINAL_TERRAIN_CLASSES_2026-11-21.md`.

Source-derived tool: `tools/re/penguinland/extract_level01_classes_from_rom.py`. Run with the private original ROM, with no external checkpoint requirement:

```sh
python3 tools/re/penguinland/extract_level01_classes_from_rom.py \
 '/private/Penguin Land (USA, Europe).sms'
```

Independent local implementation completed and returned PASS: ROM SHA, record SHA, 880 original nibbles, descriptor pointer ranges, template class uniformity, 11 exact code counts, 9 exact class totals. An equivalent normalized version of this verifier is committed on the research branch. This is **static ROM proof** and not a gameplay trace.

## 2. Exact ROM descriptor mapping

| Macrocode | ROM pointer | Example four-word template | Returned class (before E0 side effect) |
|---|---|---|---|
| 0 | 2447h | `0100 0100 0100 0100` | 00h |
| 1 | 244Fh | `2104 2105 2106 2107` | 20h |
| 2 | 2457h | `4108 4109 410A 410B` | 40h |
| 3 | 245Fh | `610C 610D 610E 610F` | 60h |
| 4 | 2467h | `8110 8111 8112 8113` | 80h |
| 5 | 246Fh | `A114 A115 A116 A117` | A0h |
| 6 | 2477h | `C118 C119 C11A C11B` | C0h |
| 7 | 247Fh | `E140 E141 E142 E143` | E0h |
| 8 | 2447h | same as code 0 | 00h |
| 9 | 2487h | `710C 710D 710E 710F` | 70h |
| A | 2447h | same as code 0 | 00h |

Counts from the 440-byte source record: code 0:424; 1:405; 2:13; 3:18; 4:1; 5:1; 6:8; 7:1; 8:2; 9:3; A:4.

**Important:** code 0 has a dynamic alternate template-selection path described in the historical research (`LD A,R`, pointer selection near 24A7h). The above table is the *static descriptor base*. Its exact rendered/queried class in every live frame cannot be asserted from this table alone. The same caution applies to subsequent VRAM updates and mutations.

## 3. Consequences for Agent A

A checked, deterministic **macrocode→initial class table** now exists for the level-1 source record. It can be generated from the provided ROM (not inferred from MSX2 pattern IDs), expanded to a 32×110 class grid or decoded on demand from 16×55 packed nibbles. The 440-byte original layout is an exceptionally compact starting representation.

**Do not yet use it as `solid_ids[]`:** ROM `0744h` returns a class-related nibble (subject to E0/C19C handling), but player and egg state handlers test different masks/values and different probe coordinates. A class value is not a universal solidity bit. Terrain changes and runtime code-0 choices require a dynamic overlay.

## 4. Next discriminating stage

Trace and classify the *response to each class* in the player (0D52h, 11D8h), egg (1547h, 16DAh) and probing helpers (078Ah,07CBh), then test on exact source-ROM contact scenarios. Start with: class 20 ordinary boundary (405 macrocells), class 40 (13), class 60 (18), class C0 (8), class E0 (1). Capture original SMS actor coordinates and actual VRAM high name-table bytes at each contact; correlate with state changes and mutation events. Only then produce a physical collision predicate and replacement rules.

## 5. Evidence boundaries and security

The initial level record is verified byte-for-byte in the original ROM; it is not dependent on old ZIP snapshots. The rendered full map is still an *offline reconstruction*, not live VDP readback. No protected original binary/map assets were committed. No GitHub Actions launched, no changes to the MSX2 engine, no modifications to shared global handoff documents.
