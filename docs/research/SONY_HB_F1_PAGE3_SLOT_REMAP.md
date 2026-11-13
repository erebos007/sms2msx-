# Sony HB-F1 page-3 RAM slot remap diagnostic

Date: 2026-11-13

## Purpose

Validate the suspected page-3 mapping fault independently of the VDP/HMMM code. The Sony HB-F1 openMSX machine definition identifies primary slot 3, secondary slot 3 as 64 KiB Main RAM. The diagnostic explicitly selects this slot for CPU address C000h using BIOS ENASLT.

## Safety and execution model

- Cartridge code executes from page 1 (ROM2).
- Before changing page 3, the diagnostic moves SP to BFF0h in page 2.
- It calls BIOS ENASLT at 0024h with A=8Fh (expanded slot 3.3) and HL=C000h.
- The stack therefore remains in page 2 while the mapping of page 3 changes.
- It records RSLREG and the BIOS SLTTBL shadow at FCC8h (primary slot 3), writes and verifies two complementary 8-byte patterns in C000h..C013h, then publishes markers.

## Result block

21 bytes at C000h:
- 00: A5h start marker
- 01: 5Ah success / E1h pattern verification failure
- 02: RSLREG result after remap
- 03: SLTTBL[3] shadow readback at FCC8h
- 04..0B: test pattern
- 0C..13: inverse pattern
- 14: 5Ah completion marker

## Run

`sh tools/run-page3-slot-probe.sh`

The runner builds a ROM2 diagnostic, executes it on openMSX Sony_HB-F1, captures the result block, and verifies both patterns byte-for-byte.

## Limitations

This probe has not yet been run when this note is first committed. It validates ENASLT-based page-3 RAM selection and read/write access only. It does not yet prove the 55-band HMMM test's buffers are correctly placed or that the HMMM runtime works. Emulator evidence is not physical hardware validation.
