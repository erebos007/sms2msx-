# Direct-Assembly VRAM Bank Reference Probe v3

Date rerun: 2026-11-13  
Machine: openMSX 21.0, Sony_HB-F1.

## Purpose

Re-run the archived direct-assembly CPU-port bank probe as a reference against the failing C bank-isolation probe.

## Method

The ROM sets R#14 to banks 0, 1, 2, and 7 in turn. For each bank, it writes a unique 16-byte incrementing signature at VRAM address 0100h, resets the read pointer, and reads the 16 bytes into a separate RAM block.

The VDP control and data accesses are direct Z80 `OUT (n),A` / `IN A,(n)` instructions. This is the historical reference implementation, not the current C backend.

## Result

**PASS — all four banks distinct**

| R#14 bank | Expected signature | Observed signature |
|---:|---|---|
| 0 | 10h..1Fh | 10h..1Fh |
| 1 | 30h..3Fh | 30h..3Fh |
| 2 | 50h..5Fh | 50h..5Fh |
| 7 | D0h..DFh | D0h..DFh |

Result markers: `C200h:C202h = 0A 00 00`.

- ROM SHA-256: `72614011953360f989285ad939119e9ed2f6a5d82c19d0fcf55a316842bbb1a1`
- 64-byte readback SHA-256: `2cb097d8c6e4264a788a287b04436298bd47b6acdf418e986c4f4992748c5c55`
- Captured readback: [vram_cpu_port_probe_v3_openmsx21.txt](vram_cpu_port_probe_v3_openmsx21.txt)

## Interpretation

The V9938 and openMSX Sony_HB-F1 model distinguish R#14 banks 0, 1, 2, and 7 correctly when accessed through the direct assembly port sequence.

This confirms that the C bank-isolation failure is not explained by a general inability of the emulator/VDP to distinguish those banks. It narrows the investigation to differences between the direct assembly reference and the C backend/test path. It does not yet identify the exact faulty operation.

## Next comparison

Compare the exact direct-assembly sequence with:
1. C backend control-port writes plus direct assembly data-port I/O.
2. Direct assembly control-port writes plus C backend data-port I/O.
3. C backend control and data-port operations.

Keep the address at 0100h initially to match this reference test, then repeat at 0000h.
