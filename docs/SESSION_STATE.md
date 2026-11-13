# Session State / Recovery Point

Last updated: 2026-11-13  
Repository: https://github.com/erebos007/sms2msx-  
Authoritative branch: `main`

## Operating rules

- Work in English: source code, comments, technical documentation, filenames, and commit messages.
- Keep `README.md` (English) and `README.fr.md` (French) synchronized, with reciprocal links.
- Commit directly to `main`; do not create working branches or pull requests unless explicitly requested.
- GitHub is the durable source of truth. At each meaningful milestone, commit code, test artefacts where appropriate, and a recovery note.
- Never report an emulator or hardware test as passing unless the measured output and method are preserved.
- Separate observed facts, hypotheses, and interpretation. Distinguish openMSX results from physical MSX hardware results.

## Project objective

Port Sega Master System **Penguin Land** to MSX2, initially targeting a V9938 system with 128 KiB VRAM (Sony HB-F1 reference). Preserve original Z80 logic where useful, but allow necessary optimizations and game-specific replacement routines. Keep an unmodified reference for regression comparisons.

## Current repository baseline

At the time of this checkpoint, `main` was at commit `eae43133dc2f043bf828d1f26e1157061e76519b` after the bilingual README update. The scaffold contains a z88dk ROM2 build, a prototype V9938 backend, and a basic VRAM probe. The backend has not yet been brought up to the more advanced diagnostic evidence summarized below.

## Durable research sources available in the working session

- Full French research journal v28: `docs/research/RESEARCH_JOURNAL_v28_FR.md`
  - SHA-256: `09ea027047508f69e81176c4e73feabaf65ae74ab3ee35f3bbd9519a752c11b7`
- Historical checkpoint archive v15 (includes ROM-derived assets, scripts, test ROMs, logs, and journal v25): `SMS2MSX_PenguinLand_CHECKPOINT_v15_2026-11-12.zip`
  - SHA-256: `05ec024df337f9141d5d0fdfe56d1950c3784814138f0fb04ae3a017b61a4773`
- Source ROM identity (do not commit the commercial ROM binary): `Penguin Land (USA, Europe).sms`, 131072 bytes, SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- Yamaha/ASCII V9938 Technical Data Book, August 1985, §4.3.1–4.3.2, printed pages 62–63:
  https://www.bitsavers.org/pdf/yamaha/Yamaha_V9938_MSX-Video_Technical_Data_Book_Aug85.pdf

## Verified emulator evidence (openMSX 21.0, Sony_HB-F1)

These are historical results preserved in checkpoint artefacts; they have not yet been rerun in the current session.

1. CPU VDP-port VRAM write/read signatures passed for R#14 banks 0, 1, 2, and 7.
2. Pointer-address tests passed at bank 2, address 0704h and bank 0, address 1700h.
3. The read sequence that passed did **not** perform an extra dummy data read after setting the read pointer. A dummy read shifted the result by one byte.
4. One HMMM transfer from page 1 to page 0, 8x8 dots, was byte-exact: 32/32 bytes, using 4 bytes per row and a 128-byte row pitch.
5. These are openMSX results, not physical Sony HB-F1 measurements.

Key artifacts and hashes:
- `direct_atlas_upload_v1_readback.bin`: 6144 bytes, SHA-256 `d11cd2b167b7b2e74bf5b53bbdb9b49d2e9b18c9f1ca35cf5d531775cc6ed61b`.
- `crosspage_compare_v4_source.bin`: 32 bytes, SHA-256 `e255e9cbfd2d8fba3a9d838013ac97c5939c0e4c96558a493c318acee006996b`.
- `crosspage_compare_v4_dest.bin`: identical to source (same SHA-256).
- `band0_direct_upload_readback_v1_page0.bin`: 2048 bytes, SHA-256 `f2b29be7c9ce7c6a51d714586894051b6812e201c1811553d6ba85a3565e530a`.

## Critical V9938 geometry

- SCREEN 5 is GRAPHIC 4: 256 dots wide, 4 bits per dot, 128 bytes per line.
- Byte address for a pixel coordinate in a SCREEN 5 page: `page_base + y*128 + floor(x/2)`.
- HMMM coordinates SX/DX and width NX are in dots. In G4, the least significant bit of SX, DX, and NX is discarded. Use even X and an effective minimum width of 2 dots.
- A 8x8-dot tile occupies 4 bytes × 8 rows = 32 bytes; successive rows are 0x80 bytes apart.
- The V9938 HMMM cross-page transfer itself is not currently implicated in the unresolved atlas discrepancy.

## Unresolved issue: atlas origin versus HMMM SX

The v4 HMMM test used source bank 2, address 0004h, and command SX=8, SY=256. The source readback matched the software atlas at byte-column 8 (pixel X=16), not byte-column 4 (pixel X=8). Multiple atlas columns share the same motif, so this does not yet prove the exact origin or which subsystem is wrong.

Do not assume an HMMM defect or change the command plan without a discriminating test.

### Required next experiment

1. Build a minimal, independent SCREEN 5 coordinate probe.
2. Write unique byte signatures at X=0,2,4,6,8,10 on a known row of page 1.
3. Read them back through the CPU VDP data port using the already-tested no-dummy-read sequence.
4. Run minimal HMMM copies (NX=2, NY=1) from each even X to separate destinations and read back each destination.
5. Repeat at X=240 and X=248, checking all 8 rows with 0x80 stride.
6. Only after the coordinate mapping is established, rerun the 64-command band0 byte comparison.

## Penguin Land code analysis (journal v28)

### Input state

Routine 06EFh establishes:
- C115h = previous six-bit input state.
- C113h = current six-bit input state.
- C114h = C115h AND C113h, i.e. bits active in both successive samples.
- Port DC input is inverted and masked to six active-high bits.
- If C2A7h is nonzero and C113h has either bit 2 or bit 3 set, those two bits are XOR-swapped. The exact semantic meaning and activation conditions of C2A7h remain unresolved.

Interpretation: high confidence that C113/C114/C115 form current/held/previous state for six active-low player inputs. Do not assign exact button names from this routine alone.

### Restart event

C17Dh is read in the main loop; nonzero redirects execution to the initialization path at 0086h. Several input/control paths write it. High-confidence interpretation: software restart / return-to-initial-state event, not merely a local action button.

### Routine 2B96h

When C110h == 1, routine 2B96h decrements C11Ch by 2, beginning from 6400h. It converts the high byte to decimal digits and writes them to C90Bh and C94Bh. It is a timed numeric/display service, not established as audio. The business meaning of the counter (seconds, progress, animation, etc.) remains unproven. Its cadence depends on the number of eligible calls.

### Remaining ROM analysis

- Disassemble consumers around 0ABAh, 4983h, and 4B77h to map input masks to actions.
- Trace all writers/readers of C2A7h.
- Trace consumers of C90Bh/C94Bh and pointers C8C3h/C903h/C943h plus tables 2C28h/2C37h.
- Establish conditions controlling C110h and therefore the actual cadence of 2B96h.
- Measure the cost of 05F1h (SAT transfer) separately from game logic.

## Toolchain status

The previous environment had z88dk 2.5 and openMSX 21.0, but the current runtime must be inspected and rebuilt if needed. Do not rely on old absolute paths without checking. The uploaded archives include the scaffold and test artefacts. Current session must establish whether the z88dk binary installation and openMSX executable are available before claiming tests can be rerun.

## Immediate execution order

1. Preserve this recovery point and the v28 journal in GitHub.
2. Inspect and correct the scaffold's misleading comments/status claims.
3. Rebuild or restore a reproducible local test environment.
4. Implement the independent SCREEN 5 coordinate/HMMM probe.
5. Run it in openMSX, preserve ROM source, TCL script, logs, readbacks, hashes, and interpretation.
6. Update this file and commit each meaningful milestone to `main`.
