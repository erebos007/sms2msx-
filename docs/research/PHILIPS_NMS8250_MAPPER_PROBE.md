# Philips NMS 8250 — RAM mapper probe

Date: 2026-11-13  
Target profile: openMSX `Philips_NMS_8250`

## Purpose

Measure the effective number of independent 16 KiB RAM segments visible through the memory slot currently selected in CPU page 2 after the MSX2 BIOS startup sequence. The expected NMS 8250 configuration is a 128 KiB mapper, i.e. eight independent segments.

This is a diagnostic, not a memory allocator and not a general-purpose scan of every slot/subslot.

## Method

1. Read the primary slot register through BIOS routine RSLREG (0138h).
2. Decode the page-2 primary slot and its expansion state from EXPTBL (FCC1h) and SLTTBL (FCC5h).
3. Keep the cartridge code in page 1 and the result block at C000h in page 3.
4. Disable interrupts.
5. For segment values 0..7, select page 2 through mapper I/O port FEh and save the byte at 8000h.
6. Write distinct markers 40h..47h to the same address in each selected segment.
7. Read back all eight segments and count distinct observed markers.
8. Restore the saved byte in each segment and restore page-2 segment 1, the standard MSX2 BIOS startup mapping.
9. Write the diagnostic result block at C000h.

The mapper registers are write-only by specification; the probe does not read port FEh. The original page-2 segment is restored to 1 based on the documented MSX2 BIOS startup convention (segments 3,2,1,0 in pages 0,1,2,3).

## Result block

17 bytes at C000h:

| Offset | Meaning |
|---:|---|
| 0 | Start marker A5h |
| 1 | 5Ah if all eight segments are independently writable/readable; E1h otherwise |
| 2 | RSLREG result |
| 3 | EXPTBL[page-2 primary slot] & 80h |
| 4 | SLTTBL[page-2 primary slot] |
| 5 | Decoded page-2 slot ID (F000SSPP format) |
| 6..13 | Readback bytes for segment 0..7 |
| 14 | Number of distinct readback values |
| 15 | Completion marker 5Ah |

The runner writes a JSON report and raw binary/text captures under `build/`.

## Interpretation and limitations

- Eight distinct markers with status 5Ah demonstrate at least eight independently addressable segments through the currently selected page-2 RAM slot. For the NMS 8250 this is consistent with 128 KiB.
- Fewer than eight distinct markers indicate aliasing or a failed RAM write/read path. The raw slot and marker data must be inspected before attributing the result to mapper capacity.
- This probe does not enumerate mappers in other slots/subslots. Standard mapper I/O ports are broadcast to all mapper devices; the tested RAM is whichever memory slot is currently selected in page 2.
- It assumes the normal MSX2 BIOS startup mapping, specifically page 2 = segment 1. It must not be used after another program has changed the mapper state without restoring the standard mapping.
- It does not prove the exact physical capacity beyond eight segments; it establishes a lower bound of eight.
- No test result is claimed until the ROM has been built and run in openMSX and the capture has been inspected.

## References

- MSX Wiki, Memory Mapper: https://www.msx.org/wiki/Memory_Mapper
- MSX Technical Handbook, slot and BIOS programming material: https://konamiman.github.io/MSX2-Technical-Handbook/
- openMSX setup guide (machine profile and ROM requirements): https://openmsx.org/manual/setup.html
