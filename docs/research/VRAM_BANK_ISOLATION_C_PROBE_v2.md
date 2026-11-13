# V9938 VRAM Bank Isolation — Root Cause and Fix

Date: 2026-11-13  
Target: openMSX 21.0, Sony_HB-F1, V9938 with 128 KiB VRAM.

## Summary

The bank-isolation failure was **not** caused by the C port wrappers or the VRAM read pipeline. The SCREEN 5 initialization wrote an incorrect value to VDP register R#8.

R#8 bit 3, named **VR**, selects the VRAM DRAM organization:
- VR=0: 16K × 1-bit or 16K × 4-bit organization.
- VR=1: 64K × 1-bit or 64K × 4-bit organization.

The Yamaha/ASCII V9938 Technical Data Book documents this in Part 1, Register Functions, R#8, printed page 4 (PDF lines 313–325): https://www.bitsavers.org/pdf/yamaha/Yamaha_V9938_MSX-Video_Technical_Data_Book_Aug85.pdf

The Sony HB-F1 BIOS startup configuration retains R#8=08h (VR=1). The previous backend SCREEN 5 table overwrote it with R#8=00h. With that setting, bank 0 and bank 2 accesses aliased in the tests. Restoring R#8=08h makes the two banks independent through the direct-assembly path and through the complete C backend API.

## Evidence

### Controlled configuration tests

All tests ran on openMSX 21.0 with the Sony_HB-F1 machine profile.

| Configuration | Bank 0 readback | Bank 2 readback | Result |
|---|---|---|---|
| BIOS defaults, only R#0/R#1 set to SCREEN 5 | 10h..17h | 80h..87h | PASS |
| Full previous SCREEN 5 table, R#8=00h | 80h..87h | 80h..87h | FAIL |
| Full SCREEN 5 table, R#8=08h | 10h..17h | 80h..87h | PASS |
| R#8=08h, full C backend address/data API | 10h..17h | 80h..87h | PASS |

The first row preserves the BIOS-provided R#8 value. The single-register isolation tests showed that explicitly clearing R#8 caused the aliasing. The corrected full-table test proves that R#8=08h restores independent bank access.

### Reproducible C backend test

Run:

```sh
tools/run-bank-isolation-probe.sh
```

The test:
1. Initializes SCREEN 5 using the production C backend.
2. Writes `10h..17h` to bank 0, offset `0100h`.
3. Writes `80h..87h` to bank 2, offset `0100h` (linear address `08100h`).
4. Reads both ranges back through the C backend.
5. Captures and verifies a 34-byte result block at CPU RAM `C000h`.

**Result: PASS**

- Bank 0 readback: `10 11 12 13 14 15 16 17`
- Bank 2 readback: `80 81 82 83 84 85 86 87`
- Result block: `A5 5A 10 11 12 13 14 15 16 17 80 81 82 83 84 85 86 87 10 11 12 13 14 15 16 17 80 81 82 83 84 85 86 87`
- ROM SHA-256: `a70b7dd54fc4fa9fdc003fac08c463e13509b649540c18de566ff25234c3f2ca`
- Result-block SHA-256: `9855649ad46850054b8a1d1f588e04e90bd5c42a26d4b9f208a69e48b5217ea7`

Raw capture: [vram_bank_isolation_result_openmsx21.txt](vram_bank_isolation_result_openmsx21.txt)  
Metadata and checksums: [vram_bank_isolation_result_openmsx21.json](vram_bank_isolation_result_openmsx21.json)

## Code change

The production SCREEN 5 table now writes R#8=08h. A comment records why this bit must match the installed DRAM organization.

This is not a universal constant for every possible V9938 board: R#8.VR describes the VRAM organization actually connected to the VDP. The current setting is validated for the Sony HB-F1 128 KiB target and its BIOS configuration. A future backend should make this board configuration explicit if supporting machines with different VRAM organizations.

## Updated interpretation of probe v1

The earlier failure report correctly records the observed aliasing, but its attribution to C port wrappers/read-ahead was only a hypothesis and is now superseded. The failure is reproduced by direct assembly when R#8.VR is cleared. See [probe v1](VRAM_BANK_ISOLATION_C_PROBE_v1.md) for the historical raw result and [probe v2](VRAM_BANK_ISOLATION_C_PROBE_v2.md) for the corrected test.

## Scope

- Confirmed in openMSX 21.0 with Sony_HB-F1 profile.
- Not yet tested on a physical Sony HB-F1.
- Does not validate every VRAM bank boundary or all HMMM command sequences.
