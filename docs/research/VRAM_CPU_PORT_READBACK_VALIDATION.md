# V9938 CPU-Port VRAM Readback Validation

Date: 2026-11-13  
Target: openMSX 21.0, Sony_HB-F1  
Scope: validate the CPU readback routine used by the band0 diagnostic. This is emulator evidence, not a physical HB-F1 measurement.

## Result

PASS. The corrected diagnostic read back both RAM staging areas byte-for-byte equal to the established band0 reference captures:

| Area | Length | Mismatches | SHA-256 |
|---|---:|---:|---|
| Page 0 staging RAM (C300h) | 2,048 | 0 | `f2b29be7c9ce7c6a51d714586894051b6812e201c1811553d6ba85a3565e530a` |
| Page 1 staging RAM (CB00h) | 6,144 | 0 | `936b3916ebbbe9cc5156eee6d6ad9b2dd58b8489403bd43416bb07e6ffa5cca7` |

The hashes match the checkpoint v15 reference files `band0_readback_page0_ram.bin` and `band0_readback_page1_ram.bin` exactly.

## Two diagnostic defects corrected

1. The byte sequence `ED 0B` is Z80 `OTDR`, not `DEC BC`. The loop needs `DEC BC` followed by the existing `LD A,B / OR C / JR NZ` termination test. Replaced `ED 0B` with `0B 00` (`DEC BC; NOP`) without changing subsequent offsets.
2. Each VRAM read setup performed an extra `IN A,(98h)` before storing the first byte. The independent CPU-port signature probe demonstrated that this extra read was unnecessary and shifted the band0 readback by one byte. Replaced that read with two NOPs in both page-read sequences.

The first correction alone did not establish correctness. The second correction removed the one-byte displacement; only after both read sequences were corrected did both complete buffers match the reference hashes.

## Final ROM

- File: `PenguinLand_MSX2_HMMM_band0_readback_v3_nodummy_both.rom`
- SHA-256: `2bd3f28dcec45cf1db3fcc8ed225190833f5bd2ab85a90422aa2b1c73c9f2533`
- ROM is a local diagnostic artefact and is not committed.

## Capture state

- Completion marker: `0A 00 00`
- BIOS R#1 shadow: `40`
- VDP R#1: `40`
- VDP R#14: `02`
- CPU: idle loop at `40E9h`

## Limits

This validates the diagnostic CPU-port readback for the 2,048-byte page0 region and 6,144-byte page1 region under openMSX 21.0 / Sony_HB-F1. It does not validate execution of all 3,520 HMMM commands, the 55-band streaming schedule, command timing, or physical hardware behavior.
