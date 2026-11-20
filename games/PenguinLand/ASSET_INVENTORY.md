# Penguin Land — original ROM asset inventory

Last updated: 2026-11-17

## Purpose and provenance

This document records the asset work already performed against the Sega Master System
reference ROM and separates source-derived data from MSX2/V9938 derivatives. It is an
inventory and recovery guide, not a claim that every runtime asset has been extracted.

Reference ROM:
- Title: Penguin Land (USA, Europe)
- File: `Penguin.Land.USA.Europe.sms`
- Size: 131,072 bytes (128 KiB)
- SHA-256: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`
- Canonical CI source: private GitHub Release `sms-roms`
- The historical Library checkpoint v11 also lists a source ROM copy and its source archive.
- The original ROM is not committed to Git and must not be uploaded as a public Actions artifact.

All ROM offsets below are physical file offsets unless explicitly identified as CPU addresses.
The historical extraction notes use an 8 × 16 KiB physical-bank model; CPU-window addresses
must always be interpreted together with the active Sega mapper bank.

## Existing source-derived extraction sets

### Initial boot/title scene

The historical ROM analysis identifies the following explicit ROM-to-VDP transfers:

| Physical bank | CPU source | Physical ROM offset | SMS VRAM destination | Size | Interpretation |
|---:|---:|---:|---:|---:|---|
| 6 | 80DCh | 180DCh | 2000h | 1560h (5,472 B) | Background patterns |
| 6 | 963Ch | 1963Ch | 3800h | 0600h (1,536 B) | 32 × 24 name table (768 words) |
| 7 | A290h | 1E290h | 0000h | 1800h (6,144 B) | 192 sprite patterns, IDs 0–191 |

The initial sprite and background patterns use SMS Mode 4 8×8, 4-bpp pattern encoding
(32 bytes per pattern). The initial name table references 171 distinct background pattern
IDs in the range 256–426. Its entries include H/V flip bits; the historical audit reports
74 H-flips and 5 V-flips, with no palette-select or priority bits set.

The initial CRAM load is a 32-byte table at physical ROM offset 1E6Eh, transferred to CRAM
indices 0–31. The historical analysis also identified five other 32-byte palette tables
loaded through the same helper:

| CPU source address | Physical source offset (when mapped as described) | Notes |
|---:|---:|---|
| 0492h | Bank-dependent; mapping must be recorded per call site | Two 16-entry halves identical |
| 1CB0h | Bank-dependent; mapping must be recorded per call site | Background and sprite halves differ |
| 1E6Eh | 1E6Eh in the initial code mapping | Initial palette |
| 209Ah | Bank-dependent; mapping must be recorded per call site | Followed by indexed CRAM updates |
| 3B67h | Bank-dependent; mapping must be recorded per call site | Two 16-entry halves identical |
| 45E2h | Bank-dependent; mapping must be recorded per call site | Mostly zero |

Do not infer semantic names such as title, gameplay, or game-over solely from the table
addresses. Call-site context still needs to be tied to observed game phases.

The palette path also contains dynamic changes:
- A 32-entry table of three-byte records at physical offset 1FCC0h supplies replacements
  for CRAM[0], CRAM[10], and CRAM[16], indexed by RAM variable C10Bh.
- Another path cycles CRAM[15] through six values: 1Dh, 2Ch, 3Eh, 3Fh, 3Eh, 2Ch.
- The exact call cadence and every visual context are not yet fully characterized.

Historical deliverables listed in checkpoint v11:
- `PenguinLand_SMS_graphics_extraction_v1.zip`
- `PenguinLand_SMS_graphics_extraction_v2_color.zip`
- `PenguinLand_SMS_initial_VRAM_partial.bin` (16 KiB partial snapshot, not a complete runtime VRAM dump)
- grayscale and color pattern sheets, initial-screen renders, CRAM CSV/JSON manifests.

### Gameplay graphics and level data

The Library checkpoint v11 lists a separate gameplay extraction set:
- `PenguinLand_SMS_game_tiles_extraction_v1.zip`
- `PenguinLand_SMS_game_tiles_VRAM_partial.bin` (16 KiB partial snapshot)
- `PenguinLand_SMS_game_tiles_manifest.json`
- background tile and sprite tile PNG sheets
- `PenguinLand_SMS_game_palette_209A.png`

It also lists:
- `PenguinLand_SMS_level_data_v1.zip`
- `PenguinLand_SMS_level_data_manifest.json`
- `PenguinLand_SMS_level_records_index.csv`
- level-map previews, including the level 1 world-map preview.

The historical analysis reports level records of 440 bytes and a table of pointers near CPU address 20E9h. Do not treat all bytes as map cells: the old activity log explicitly records unresolved non-map data and an unresolved discrepancy between four-word descriptors and a two-word transfer path. Their semantics must be established by tracing runtime consumers.

### Level 1 compact MSX2 assets

The current Git repository's runtime uses a compact 32 × 110 tilemap (7,040 bytes) and
90 packed 8×8 4-bpp patterns (2,880 bytes). The CPU-stream renderer consumes these 90
patterns directly as 32-byte tiles. The HMMM path uses a page-1 atlas layout and reads
patterns by:
- `SX = (pattern & 15) * 8`
- `SY = 256 + (pattern >> 4) * 8`
- `DX = column * 8`
- `DY = (band & 15) * 16 + row * 8`

The 6,144-byte HMMM atlas and 2,880-byte compact 90-pattern pack are now proven to contain the same 90 patterns byte-for-byte after applying the SCREEN 5 128-byte scanline stride. The atlas is a full-width 256×48-pixel slab with the 90 tiles in a 16×6 grid on the left half; the right half and six unused slots are zero-filled. The exact mapping is pinned in `assets/level01_hmmm_atlas_layout_manifest.json`.

Other derived assets:
- 55-band HMMM command plan: 52,800 bytes, 3,520 records × 15 bytes.
- Level 1 HMMM runtime scheduler and CPU-stream scanline renderer.
- V9938 SCREEN 5 palette and page-0/page-1 test assets.

These are MSX2 derivatives, not original SMS ROM assets. Keep them in a separate provenance
class and never overwrite the SMS source data with them.

## Existing coverage versus remaining work

| Asset family | Existing evidence | Remaining work |
|---|---|---|
| Initial SMS patterns/name table | Explicit ROM transfers, decoded sheets, partial VRAM snapshot | Re-run extractor from the pinned ROM and compare byte-for-byte; map later mutations |
| Initial and alternate CRAM tables | Six 32-byte tables and dynamic write paths identified | Rebuild call-site/context timeline and verify all indexed table offsets |
| Gameplay background/sprite patterns | Separate extraction archive and sheets | Reconcile with actual VDP upload traces and complete runtime pattern usage |
| Level records | Archive, manifest, record index, previews | Decode all non-map fields by tracing readers/writers |
| Level 1 compact map/atlas | 32×110 map, 90 patterns; V9938 derivatives and CI byte comparisons | Preserve exact original-source offsets and reproduce compact conversion from source ROM |
| Animated sprites/object descriptors | SMS SAT generation and descriptor format partially traced | Enumerate all descriptor tables, frame sequences, object classes and runtime changes |
| Audio/PSG | PSG port and some code paths identified elsewhere | Extract sound driver/data, instruments/effect tables and validate playback sequences |
| Other screens/menus/transitions | Multiple palette contexts and startup graphics exist | Capture each phase in Gearsystem and associate ROM/VRAM/CRAM writes with assets |

## Required canonical asset pipeline

For each future extracted asset, retain:

1. source ROM SHA-256;
2. physical ROM offset(s), length(s), and mapper-bank/CPU-window context;
3. extraction script revision and exact command line;
4. raw extracted bytes and SHA-256;
5. decoded representation, explicit format/dimensions/stride/bit order;
6. conversion script/revision and target format, if converted;
7. decoded/converted output hashes;
8. validation evidence (static byte checks, Gearsystem captures/state, or openMSX VDP comparison).

Suggested separation inside this game module:

- `assets/source/`: immutable byte-exact slices from the SMS ROM plus provenance manifest;
- `assets/decoded/`: SMS-native decoded patterns, maps, palettes, descriptors and audio data;
- `assets/msx2/`: V9938-ready atlases, maps, palettes and generated command streams;
- `tools/extract/`: deterministic ROM readers, decoders and validators.

Large binary assets may remain in a controlled private Release or Library archive when necessary,
but the extraction scripts, manifests, hashes and reproduction instructions belong in Git.

## Next audit sequence

1. Recover the newest Library checkpoint and the exact current research journal; checkpoint v11 is historical, not assumed to be the latest.
2. Reproduce the initial ROM-to-VRAM/CRAM extraction directly from the pinned ROM, including all three initial transfer blocks and the six palette call sites.
3. Recover the gameplay tile extraction and level-data archive; verify every file against its checkpoint manifest.
4. Trace all runtime VDP uploads and CRAM mutations in Gearsystem, correlating physical ROM offsets, mapper state, frame number and VRAM/CRAM destination.
5. Resolve level-record non-map fields and the four-word/two-word descriptor discrepancy.
6. Enumerate animated sprite descriptors and sound data only after tracing their consumers.
7. Promote verified extractors into versioned scripts and add regression tests; do not mark a family complete merely because a PNG preview exists.

## Evidence sources

- Library: `SMS2MSX_PenguinLand_CHECKPOINT_manifest_v11.json` (165-file historical checkpoint inventory).
- Library: `SMS2MSX_PenguinLand_Research_Journal_v15_2026-11-12.md` (ROM/VDP/CRAM analysis).
- Library: `SMS2MSX_PenguinLand_ACTIVITY_LOG_2026-11-12.md` (open questions and unresolved level-record fields).
- Git: `games/PenguinLand/runtime/level01_stream.c`, `games/PenguinLand/runtime/level01_cpu_stream.c`,
  `games/PenguinLand/runtime/README.md`.
- Git: `games/PenguinLand/research/LEVEL01_55_BAND_COMMAND_AUDIT.md`.

## Audit checkpoint — 2026-11-16

This inventory consolidates the initial ROM transfer and palette evidence
available in the historical research material. It does not claim that all
historical Library assets have been recovered or revalidated in the current
working environment.

### Provenance boundary

- ROM reference: 131,072 bytes; SHA-256
  `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- Historical checkpoint v11 is an inventory source, not assumed to be the
  latest checkpoint. Earlier work identified a newer v15 checkpoint and
  research journal v28; those exact files must be recovered and hash-checked
  before treating their contents as current.
- The inventory's initial VRAM/CRAM transfer notes preserve CPU addresses,
  physical offsets, mapper context, destination and length separately.
  An unresolved CPU address must not be converted to a physical ROM offset
  without the active mapper bank and CPU window at the transfer call site.

### Important unresolved asset distinction

The following are not interchangeable and have not yet been reconciled:

| Asset | Size | Current known role |
|---|---:|---|
| HMMM atlas page 1 | 6,144 bytes | SMS-derived atlas staged in V9938 page 1 for HMMM source reads |
| Compact CPU-stream pattern pack | 2,880 bytes | 90 packed 4bpp 8×8 patterns consumed by the scanline renderer |

Do not assume the size difference is padding, unused slots or a simple
repacking. Required proof: identify each producer/extractor, compare decoded
pattern pixels and ordering, map source ROM slices, and verify hashes.

### Reproducible extraction requirements

For each ROM-derived asset, the canonical record must include:
- source ROM SHA-256;
- physical offset, length, mapper bank and CPU-window address;
- extraction script revision and exact command;
- extracted byte SHA-256;
- decoded format, dimensions, stride and bit/plane ordering;
- conversion revision, output hash and validation evidence.

### Current completion state

- Initial VRAM transfer inventory: byte-exact regeneration completed and hashes are pinned in the manifest below.
- All six 32-byte CRAM upload tables and the BCC0h indexed mutation table are byte-extracted; the 45E2h source is mapped to bank 1 by high-confidence static inference, with runtime confirmation pending. Frame-by-frame Gearsystem correlation remains outstanding.
- 6,144-byte HMMM atlas versus 2,880-byte compact pack: exact layout relationship verified; runtime validation of the archived HMMM test ROM remains separate.
- Level records, animated sprite descriptors and PSG/audio extraction:
  incomplete.
- The deterministic initial VDP extractor, HMMM atlas packer and nine host-side tests are now in Git; extracted binary outputs remain outside the repository.

Next: recover the latest Library checkpoint/journal, then implement and test
the ROM-slice extraction pipeline before expanding the asset catalogue.

## Byte-exact initial VDP extraction — 2026-11-16

The source ROM was recovered from the Library and independently checked:
- Size: 131,072 bytes.
- SHA-256: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.

A reproducible extractor is now in `tools/extract/penguinland_initial_vdp.py`.
It validates the ROM hash before writing any output, keeps mapper bank, CPU
window address and physical ROM offset as separate fields, and writes a
machine-readable manifest. The original ROM and extracted copyrighted byte
slices are not committed.

The local extraction reproduced these exact slices:

| Asset | Bank / CPU source | Physical ROM offset | Length | SHA-256 |
|---|---|---:|---:|---|
| Background patterns | 6 / 80DCh | 180DCh | 5,472 | `78a4940099de08124a670fdcf787f0526967c8a1cef03092880c2219801c6d77` |
| Initial name table | 6 / 963Ch | 1963Ch | 1,536 | `73beb94d6feb925696894a1d4c78547b8f44124bab34a2035f4152e8c7088b22` |
| Sprite patterns | 7 / A290h | 1E290h | 6,144 | `e3a2be3b3bb287e163295bb79105496e44877f505bde07450e81fa47338fa036` |
| Initial CRAM | 0 / 1E6Eh | 01E6Eh | 32 | `a32b30576459a49c4b48e4806f694202453ddecea888da0b1f9b967d384ca761` |
| Level palette triplets | 7 / BCC0h | 1FCC0h | 96 | `634a002bcbed3472f09467e812e59e494f07e928f10198a5ea32449d55d78886` |

The mapper conversion explicitly uses the active CPU window:
`physical = bank * 0x4000 + (cpu_address - window_start)`, where
`window_start` is 4000h for 4000h–7FFFh and 8000h for 8000h–BFFFh.
The fixed bank-0 window 0000h–3FFFh maps directly to physical offsets.
This distinction was caught and corrected while validating the extractor.

The decoded 768-word initial name table independently reproduces:
- 171 unique pattern IDs, minimum 256, maximum 426;
- 74 H-flip entries and 5 V-flip entries;
- zero palette-bit and zero priority-bit entries.

The generated 16 KiB partial VRAM image has SHA-256
`7409420efbe56ab219e50eecf2ac62074f14eb0d35c64aaaa29c30ffe38fd95d`.
It populates only sprite patterns 0000h–17FFh, background patterns
2000h–355Fh, name table 3800h–3DFFh and the D0h SAT terminator at 3F00h.
All other bytes are zero-filled placeholders, not a claim about runtime VRAM.

Expected output hashes and provenance are pinned in
`games/PenguinLand/assets/initial_vdp_extraction_manifest.json`.
Five initial-VDP tests cover bank-window mapping, CRAM/VRAM address separation,
manifest checks and name-table flags; four atlas-packer tests cover stride,
zero padding and round-trip packing. All nine passed locally. Full local
extraction against the hash-pinned Library ROM also passed end-to-end assertions.

### CI provenance gate

The Gearsystem MCP Lab now invokes the extractor on the private ROM staged in
the runner and verifies the output against the checked-in expected manifest.
Only the JSON manifest is retained in the Actions artifact; source ROM and
extracted binary payloads are deleted and are not published. This validates
the deterministic extraction pipeline in CI when the next post-change run is
inspected. It does not validate runtime VDP uploads or gameplay.

## CRAM table source resolution — 2026-11-16

A direct byte search for each journal-v28 instruction sequence
`LD HL,source / CALL 05C8h` confirmed the call sites and source addresses.
Four additional tables are in the fixed bank-0 CPU window 0000h–3FFFh, so
their physical offsets are exactly their CPU addresses:

| Source | CALL 05C8h at | Physical ROM offset | SHA-256 |
|---|---:|---:|---|
| 0492h | 031Eh | 00492h | `192e4cd842ce96d7efa98dcc1d53f43f639aa74b6806d32500a057eb6963d7bc` |
| 1CB0h | 1C83h | 01CB0h | `987eb112ebfe7bf48aa978a9b148d5e5d2e23448382be0428ce5350e20232543` |
| 1E6Eh | 1E4Bh | 01E6Eh | `a32b30576459a49c4b48e4806f694202453ddecea888da0b1f9b967d384ca761` |
| 209Ah | 2075h | 0209Ah | `e49435ec47b37d38c5a7f30eb8faf496af424f66dddffc5585e3ba7b7dfeec33` |
| 3B67h | 3B52h | 03B67h | `a627ba6c57fb9e962c9d3ea9a4d639e8f9d7626affecb6aeb1da76e505a4d64a` |
| 45E2h | 4573h | 045E2h (bank 1) | `f869b1212894c1e8fbfb2f6392c2cc0efa5eaa63e1e09d387493bee287db5e5a` |

All six tables are 32-byte CRAM writes beginning at CRAM index 0 through
the shared helper `05C8h`. Their hashes were independently recomputed from
the pinned ROM and reproduced by the extractor.

The 45E2h source (call at 4573h) is in the banked CPU window 4000h–7FFFh.
Its instruction sequence `LD HL,45E2h / CALL 05C8h` is stored at physical
offset 4570h in Sega 16 KiB bank 1 (bytes: `21 E2 45 CD C8 05`).

Runtime mapper traces from Gearsystem 3.9.25 confirm that the CPU window
4000h–7FFFh remained mapped to 8 KiB segments 002/003 (Sega 16 KiB bank 1)
through cold boot, Round Select, level entry and an extended idle interval.
Writes to mapper address FFFFh changed the 8000h–BFFFh window only; the
4000h–7FFFh pair remained 002/003. This confirms the bank mapping during the
observed execution window, but the exact call at 4573h has not yet been seen
in the instruction trace and the 45E2h table has not yet been matched to a
runtime CRAM upload.

The runtime CRAM trace currently matches four of the six extracted 32-byte
tables byte-for-byte: 0492h (observed twice), 1CB0h, 1E6Eh and 209Ah.
The 3B67h and 45E2h uploads have not yet been observed. Trace evidence and
analysis tooling are documented in the Gearsystem scenario README and
`tools/analyze_gearsystem_palette_trace.py`.

The 96-byte table at CPU BCC0h / physical offset 1FCC0h is a different object:
32 three-byte records selected by the level index, each updating CRAM[0],
CRAM[10] and CRAM[16]. It is not a bulk 32-byte CRAM upload.

## HMMM atlas byte-layout reconciliation — 2026-11-16

The historical archives `Level1_V9938_runtime_assets_v1.zip`,
`HMMM_atlas_command_plan_v2.zip` and `HMMM_atlas_test_v2.zip` were recovered
from the Library and inspected directly.

| Asset | Size | SHA-256 |
|---|---:|---|
| Compact 90-pattern pack | 2,880 | `1666d737c1d2731994af1e40ee278aba90f536069558a937b459343bb85de22b` |
| HMMM page-1 atlas slab | 6,144 | `d11cd2b167b7b2e74bf5b53bbdb9b49d2e9b18c9f1ca35cf5d531775cc6ed61b` |
| Compact tilemap | 7,040 | `d2c42c1a8ca595fd1dbf66aaf72714dcd61b1db9d5e721995ca0c42fa12d32c7` |
| 55-band HMMM command plan | 52,800 | `210a213b68477c8d879f43aee563edec4c3b35995a6015ef275fb81964e6cc44` |
| HMMM test v2 ROM | 32,768 | `063bae0212ad02b50be950558406e389b17475ba6e5eb0b423ec9ca1bda86ce8` |

The size discrepancy is a layout distinction, not a different pattern set:

- Compact pack: 90 tile-major patterns, 32 bytes each, 8 rows ×4 bytes.
- HMMM atlas: 48 SCREEN 5 scanlines, 128 bytes per scanline (256 pixels),
  forming a 256×48-pixel VRAM slab at page 1, logical Y=256.
- The 90 patterns occupy a 16-column ×6-row grid in the left 128 pixels.
- Atlas right half x=128..255 is zero-filled.
- Pattern slots 90..95 are zero-filled.
- Padding is 3,072 bytes for the right half plus 192 bytes for six unused slots.

For pattern `p`, tile coordinates are `tx=p%16`, `ty=p//16`. Its four
bytes on tile row `r` are at:
`((ty*8+r)*128)+(tx*4)`.

A repacker extracted all 90 patterns from the 6,144-byte atlas and reproduced
the 2,880-byte compact pack exactly (SHA-256 match). The reverse packer
`tools/extract/pack_level01_hmmm_atlas.py` also regenerates the 6,144-byte
atlas byte-for-byte from the compact pack. This closes the earlier
layout/padding discrepancy.

The HMMM test v2 ROM embeds the same 6,144-byte atlas at offset 188; the
embedded payload hash matches the standalone atlas. Its 1,350-byte command
table at offset 6,332 also matches its manifest. The v2 assembly corrects
R#17 to 20h so AII=0 and OTIR auto-increments R#32 through R#46. The archive
explicitly states that this test ROM was **not runtime-tested**; static
byte-layout validation must not be promoted to emulator or hardware PASS.

Expected layout/provenance is pinned in
`games/PenguinLand/assets/level01_hmmm_atlas_layout_manifest.json`.
The packer has four unit tests; the complete host-side suite now has nine
tests (five initial-VDP extractor + four atlas packer).

The 90 HMMM test v2 command descriptors were also decoded independently.
Every record has the expected source coordinates for its pattern index,
destination coordinates in a 16×6 grid, NX=NY=8, R#45=00h and R#46=D0h.
The descriptor table hash and embedded ROM payload hash both match the
archive manifest. This remains static validation; no HMMM command was run
in an emulator during this audit.


## Runtime validation checkpoint — 2026-11-17

The isolated HMMM atlas derivative is now runtime-validated using
`PenguinLand_MSX2_HMMM_atlas_test_v5.rom` (32 KiB; SHA-256
`ffaf3fbc9312cbb8d215117cd3900e56ef4cabeedb1b073040c29f62d1c5bd73`).

- 90/90 HMMM commands were observed in openMSX 21.0 native VDP command trace.
- Both generic `C-BIOS_MSX2_64K` and Sony HB-F1 profiles passed.
- Page 0 and page 1 physical VRAM readbacks (6,144 bytes each) both match
  `level01_hmmm_atlas_page1.bin` exactly:
  `d11cd2b167b7b2e74bf5b53bbdb9b49d2e9b18c9f1ca35cf5d531775cc6ed61b`.
- Final stage marker C200h=`0Ah`; remaining HMMM count=`0000h`.

The earlier v2 ROM did not complete in runtime; its 16-command trace is not a
PASS. v5 is the validated artifact. This validation covers the isolated atlas
upload/copy only, not the 55-band streaming scheduler or full game.

Detailed report:
`research/HMMM_ATLAS_RUNTIME_VALIDATION_2026-11-17.md`.

Evidence bundle in the user Library:
`/SMS2MSX/PenguinLand/Runtime/HMMM_atlas_runtime_validation_2026-11-17.zip`.


## SCREEN 4/G3 Round 01 palette extraction

- A 16-byte Round 01 background CRAM subset is stored as `assets/level01_sms_cram.bin.b64`; its decoded binary SHA-256 is `30db728f6575e9a326f1935e823dd683c7666f45eedcc9399b01315ac9e89acd`.
- The source is bytes 0..15 of the 32-byte `initial_cram.bin` block at physical ROM offset `01E6Eh`; the complete block SHA-256 is `a32b30576459a49c4b48e4806f694202453ddecea888da0b1f9b967d384ca761`.
- The final bulk CRAM upload in the bounded 333-frame Gearsystem 3.9.25 Round 01 entry/settle trace matched the source block. This does not exclude later dynamic CRAM writes.
- Converter: `tools/extract/convert_sms_cram_to_v9938.py`. SMS 2-bit channel levels map to V9938 levels `[0,2,5,7]`; converted palette SHA-256 `65f7842334fdff74b556d740a0b140a5e349a4f72758561e877f54eeb100c500`.
- Reproduction and manifest: `assets/level01_sms_cram_manifest.json`. The probe scripts decode the base64 asset to a local ignored binary before building.


## SCREEN 4/G3 world PNT stream

The packer emits:
- `screen4_g3_pnt_32.bin`: initial 32×32 PNT ring (1,024 bytes).
- `screen4_g3_pnt_world.bin`: complete 32×110 world PNT (3,520 bytes).

For scroll-row transition k=1..86, advance R#23 to k×8 modulo 256, then write world row k+31 into ring slot (k+31)&31. The final viewport at scroll row 86 contains world rows 86..109; ring rows 110..117 are blank. The 86-row emulator test and exact VRAM readback are documented in docs/reports/SCREEN4_G3_WORLD_ROW_STREAM_VALIDATION_2026-11-20.md.
