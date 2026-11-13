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

The recovery point was first committed at `772ce12`; the V9938 findings at `b95159f`; status/backend documentation corrections at `f93c172` and `47a353b`; and the VDP comment correction at `567a014`. The SCREEN 5 coordinate/HMMM diagnostic source was then added at `1322645`. Verify the live `main` HEAD before making changes.

The scaffold contains a z88dk ROM2 build, a prototype V9938 backend, and an initial VRAM probe. The new coordinate/HMMM probe has not yet been compiled or run.

## Research journal and source archive

A full French research journal v28 was present in the current working filesystem:
- `/mnt/data/sms2msx_v11/SMS2MSX_PenguinLand_Research_Journal_v28_2026-11-13.md`
- SHA-256: `09ea027047508f69e81176c4e73feabaf65ae74ab3ee35f3bbd9519a752c11b7`

It has **not yet been copied into GitHub**. Do not claim that `docs/research/RESEARCH_JOURNAL_v28_FR.md` exists. The key findings from its latest sections are summarized in [V9938 findings](research/V9938_VRAM_HMMM_FINDINGS.md) and this recovery file. The original checkpoint archive v15 is also still available locally:
- `/mnt/data/SMS2MSX_PenguinLand_CHECKPOINT_v15_2026-11-12.zip`
- SHA-256: `05ec024df337f9141d5d0fdfe56d1950c3784814138f0fb04ae3a017b61a4773`

Source ROM identity (do not commit the commercial ROM binary): `Penguin Land (USA, Europe).sms`, 131072 bytes, SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.

Primary V9938 reference: Yamaha/ASCII *V9938 MSX-VIDEO Technical Data Book*, August 1985, §4.3.1–4.3.2, printed pages 62–63:
https://www.bitsavers.org/pdf/yamaha/Yamaha_V9938_MSX-Video_Technical_Data_Book_Aug85.pdf

## Historical emulator evidence (openMSX 21.0, Sony_HB-F1)

These are results preserved in checkpoint artefacts; they have not yet been rerun in the current session.

1. CPU VDP-port VRAM write/read signatures passed for R#14 banks 0, 1, 2, and 7.
2. Pointer-address tests passed at bank 2, address 0704h and bank 0, address 1700h.
3. The passing read sequence did **not** perform an extra dummy data read after setting the read pointer. A dummy read shifted the result by one byte.
4. One HMMM transfer from page 1 to page 0, 8x8 dots, was byte-exact: 32/32 bytes, using 4 bytes per row and a 128-byte row pitch.
5. These are openMSX results, not physical Sony HB-F1 measurements.

Key artifacts and hashes:
- `direct_atlas_upload_v1_readback.bin`: 6144 bytes, SHA-256 `d11cd2b167b7b2e74bf5b53bbdb9b49d2e9b18c9f1ca35cf5d531cc6ed61b`. 
- `crosspage_compare_v4_source.bin` and `crosspage_compare_v4_dest.bin`: 32 bytes each, identical SHA-256 `e255e9cbfd2d8fba3a9d838013ac97c5939c0e4c96558a493c318acee006996b`.
- `band0_direct_upload_readback_v1_page0.bin`: 2048 bytes, SHA-256 `f2b29be7c9ce7c6a51d714586894051b6812e201c1811553d6ba85a3565e530a`.

## Critical V9938 geometry

- SCREEN 5 is GRAPHIC 4: 256 dots wide, 4 bits per dot, 128 bytes per line.
- Byte address for a pixel coordinate in a SCREEN 5 page: `page_base + y*128 + floor(x/2)`.
- HMMM coordinates SX/DX and width NX are in dots. In G4, the least significant bit of SX, DX, and NX is discarded. Use even X and an effective minimum width of 2 dots.
- An 8x8-dot tile occupies 4 bytes × 8 rows = 32 bytes; successive rows are 0x80 bytes apart.
- The V9938 HMMM cross-page transfer itself is not currently implicated in the unresolved atlas discrepancy.

## Atlas upload discrepancy — BIOS issue identified; C backend bank isolation still open

The original loader calls Sony BIOS LDIRVM at 005Ch with DE=8000h. Disassembly of the HB-F1 BIOS shows that the normal LDIRVM path calls 07F4h, which explicitly writes R#14=0 before programming the 14-bit address. Runtime values FCAFh=00h and FAFCh=00h select this normal path. Therefore the transfer targets bank 0, address 0000h, not bank 2, address 0000h.

The direct-upload ROM bypasses LDIRVM, sets R#14=2 explicitly, and uploads 6144 bytes to bank2:0000h. Full readback is byte-identical to the source atlas. A subsequent HMMM test using this direct-upload ROM copies the expected tile for SX=8, SY=256 to page 0: 32/32 bytes exact. This validates the assembly direct-upload path. However, the new C bank-isolation probe returned bank2 signatures for both bank0 and bank2 reads, so the C backend's multi-bank access path is not yet validated. The provenance of the old stale/non-atlas bytes observed in bank2 in the BIOS-loaded test is still unproven.

See [Sony BIOS LDIRVM banking analysis](research/BIOS_LDIRVM_VRAM_BANKING.md), [C bank-isolation probe](research/VRAM_BANK_ISOLATION_C_PROBE_v1.md), and [direct-assembly reference probe](research/VRAM_BANK_ASM_REFERENCE_v3.md).

### SCREEN 5 coordinate/HMMM diagnostic — partial PASS in openMSX

`tests/vdp/v9938_screen5_coord_hmmm_probe.c` writes unique signatures at SCREEN 5 X coordinates 0, 2, 4, 6, 8, 10, 240, and 248 on page 1 / Y=256. It reads them back through the CPU port, then issues HMMM NX=2, NY=1 copies to page 0 / Y=32 and reads destinations back.

Result block at CPU RAM C000h: magic A5h, status 5Ah PASS, eight CPU source bytes, eight HMMM destination bytes, and eight expected signatures.

Result: CPU source readback and HMMM destination readback both returned `31 42 53 64 75 86 97 A8`; status byte was `5Ah`. This verifies the tested signatures and coordinates, but a later bank-isolation probe found that the C data-port path returns bank2 data for both bank0 and bank2. Therefore this probe is **not accepted as proof of bank independence or physical cross-page access**. The independent direct-upload assembly HMMM test remains the valid cross-page proof. Details and hashes are in `docs/research/SCREEN5_COORDINATE_PROBE_v1.md` and `docs/research/VRAM_BANK_ISOLATION_C_PROBE_v1.md`.

### Required next experiment

1. Isolate the C data-port bank-selection failure with direct-assembly read/write combinations.
2. Inspect the alternative BIOS LDIRVM path at 079Ch and determine whether it can support banked VRAM.
3. Fix and regression-test C backend bank selection before using it for renderer transfers.
4. Rerun the complete 64-command band0 test with row-stride-aware source and destination readback.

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

When C110h == 1, routine 2B96h decrements C11Ch by 2, beginning from 6400h. It converts the high byte to decimal digits and writes them to C90Bh and C94Bh. It is a timed numeric/display service, not established as audio. The business meaning of the counter and exact cadence remain unknown.

### Remaining ROM analysis

- Disassemble consumers around 0ABAh, 4983h, and 4B77h to map input masks to actions.
- Trace all writers/readers of C2A7h.
- Trace consumers of C90Bh/C94Bh and pointers C8C3h/C903h/C943h plus tables 2C28h/2C37h.
- Establish conditions controlling C110h and therefore the actual cadence of 2B96h.
- Measure the cost of 05F1h (SAT transfer) separately from game logic.

## Toolchain recovery status

The current runtime did not contain the previous binary installation. z88dk 2.5 source was unpacked to `/mnt/data/z88dk`; Flex, Bison, and Modern::Perl packages were installed from local archives. The generated `cpu_rules_action.c` (6.7 MiB) exceeded the initial build time limit at `-O3`; compiling that object at `-O0` allowed the assembler build to complete. The toolchain now builds the project ROMs successfully. openMSX 21.0 was extracted to `/mnt/data/openmsx21`; the Sony HB-F1 machine profile and five system ROMs were restored from checkpoint v15 and their SHA-1 values match the profile. `tools/validate-toolchain.sh` and `tools/run-screen5-probe.sh` pass. The full 6144-byte atlas upload/readback was rerun and is byte-identical; a direct-upload HMMM cross-page test also passed 32/32 bytes.

## Immediate execution order

1. Finish or otherwise restore the z88dk assembler build; verify `zcc`, `z80asm`, and `ZCCCFG`.
2. Restore openMSX system ROMs and the Sony_HB-F1 machine profile.
3. Compile the new SCREEN 5 coordinate/HMMM probe.
4. Capture and interpret its RAM result block.
5. Update this file and commit the source, TCL, logs, binary readbacks, hashes, and conclusions to `main`.
