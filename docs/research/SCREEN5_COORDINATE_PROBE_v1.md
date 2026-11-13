# SCREEN 5 Coordinate and Minimal HMMM Probe — v1

Date: 2026-11-13  
Target: openMSX 21.0, custom Sony_HB-F1 profile, V9938, 128 KiB VRAM.

## Purpose

Resolve whether the earlier atlas/HMMM discrepancy could be caused by SCREEN 5 X-coordinate quantization, byte addressing, or the CPU-side VRAM pointer path.

The test writes distinct bytes at selected page-1 coordinates using CPU VRAM addressing, reads those bytes back, copies one byte from each selected X coordinate with HMMM, then reads the destination bytes back.

## Method

- SCREEN 5 / GRAPHIC 4.
- Page 1 source row: global Y=256, physical VRAM base 0x8000.
- Page 0 destination row: Y=32, physical VRAM address 0x1000.
- Tested even X coordinates: 0, 2, 4, 6, 8, 10, 240, 248.
- Expected byte values: 31 42 53 64 75 86 97 A8.
- CPU byte address formula used: `page_base + y*128 + floor(x/2)`.
- HMMM parameters per copy: NX=2 dots (one byte in G4), NY=1, command D0h.
- The probe disables CPU interrupts so an ISR cannot alter R#15 while status register 2 is being polled.
- The result is captured from RAM C000h..C019h through the openMSX debugger.

Reproduce with:

```sh
tools/run-screen5-probe.sh
```

The runner builds the ROM, starts openMSX with Sony_HB-F1, captures the RAM result block, and verifies every byte.

## Result

**PASS — openMSX only**

| Check | Expected | Observed |
|---|---|---|
| CPU source readback | 31 42 53 64 75 86 97 A8 | 31 42 53 64 75 86 97 A8 |
| HMMM destination readback | 31 42 53 64 75 86 97 A8 | 31 42 53 64 75 86 97 A8 |
| Probe status | 5Ah | 5Ah |
| Result block length | 26 bytes | 26 bytes |

Raw result block:

`A5 5A 31 42 53 64 75 86 97 A8 31 42 53 64 75 86 97 A8 31 42 53 64 75 86 97 A8`

- ROM SHA-256: `362354fbd607920935ebb94f65cf6775c144adf5ac296b718bf0af49c9155b4b`
- Result block SHA-256: `a68751f0a905b31bb20224a51e66267ff746a6e5eac0942df9bb7ba39df01645`
- Captured result hex: [screen5_probe_result_openmsx21.txt](screen5_probe_result_openmsx21.txt)
- Machine/emulator and checksum record: [screen5_probe_result_openmsx21.json](screen5_probe_result_openmsx21.json)

## Interpretation

For the eight tested coordinates, CPU VRAM byte addressing and HMMM source/destination coordinate mapping agree with the SCREEN 5 G4 rule: two dots per byte, 128 bytes per line, and even X coordinates.

This verifies the tested signature and HMMM coordinate path, but a later bank-isolation probe found that the C data-port path returns bank2 signatures for both bank0 and bank2 reads. Therefore this test is not accepted as proof of independent VRAM bank selection or physical cross-page CPU readback. The separate direct-upload assembly cross-page test is the valid cross-page reference; see [BIOS LDIRVM banking analysis](BIOS_LDIRVM_VRAM_BANKING.md) and [C bank-isolation probe](VRAM_BANK_ISOLATION_C_PROBE_v1.md).

It does **not** yet explain why the previous atlas readback at bank2:0004h matched a repeated motif at byte-column 8 (pixel X=16) rather than the expected byte-column 4 (pixel X=8). The atlas upload origin, source coordinate setup, and exact source data must still be traced.

## Scope and limitations

- This is an emulator result. No physical Sony HB-F1 measurement has been performed.
- The test covers eight X positions on one source and destination row; it does not validate all Y boundaries, all page boundaries, overlap behavior, or all 64 band0 commands. Its C data-port readback is also subject to the bank-isolation failure described above.
- The command engine timeout path is implemented, but no timeout occurred in this run.
- The provisional SCREEN 5 register table has not been fully audited against the Yamaha data book.

## Next steps

1. Read back the full 6144-byte atlas from bank 2 with the corrected row pitch and compare it byte-for-byte against the upload stream, including the first bytes.
2. Trace the atlas upload pointer initialization and any leading offset.
3. Reconcile atlas source coordinates and command-plan SX values.
4. Run the complete 64-command band0 test using 0x80 row stride and preserve each source/destination block.
