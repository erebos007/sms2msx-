# Penguin Land — original ROM asset inventory

Last updated: 2026-11-16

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

The repository documents a 6,144-byte atlas upload to VRAM page 1. This is a distinct
VDP-layout artifact from the 2,880-byte compact 90-pattern source. Its exact packing,
padding/unused slots and relation to the historical archive must be reconciled from the
actual binary files before either size is treated as interchangeable.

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

- Initial VRAM transfer inventory: documented from prior static analysis;
  byte-exact regeneration from the source ROM has not been rerun in this
  continuation.
- Palette call sites and mutation routines: identified in prior analysis;
  frame-by-frame Gearsystem correlation remains outstanding.
- 6,144-byte versus 2,880-byte atlas relationship: unresolved.
- Level records, animated sprite descriptors and PSG/audio extraction:
  incomplete.
- No new extractor or binary asset was generated in this continuation.

Next: recover the latest Library checkpoint/journal, then implement and test
the ROM-slice extraction pipeline before expanding the asset catalogue.
