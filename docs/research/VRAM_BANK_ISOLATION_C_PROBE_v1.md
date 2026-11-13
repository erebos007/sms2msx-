# VRAM Bank-Isolation Probe — C Data-Port Path

Date: 2026-11-13  
Target: openMSX 21.0, Sony_HB-F1, V9938 SCREEN 5.

## Purpose

Check that CPU VRAM accesses to R#14 bank 0 and bank 2 remain independent when the data-port operations use the current C backend wrappers.

To isolate the issue, this probe uses direct Z80 assembly for R#14 selection and VRAM pointer setup, but calls the current C backend functions for VRAM data reads and writes.

## Method

1. Select bank 0, address 0000h; write bytes 10h..17h.
2. Select bank 2, address 0000h; write bytes 80h..87h.
3. Select bank 0, address 0000h; read eight bytes to C002h..C009h.
4. Select bank 2, address 0000h; read eight bytes to C00Ah..C011h.
5. Capture the result block through the openMSX debugger.

The probe disables CPU interrupts. The bank and pointer sequences are explicit assembly:
- Bank 0: write 00h then 8Eh to port 99h.
- Bank 2: write 02h then 8Eh to port 99h.
- Pointer 0000h: write 00h then 00h (read) or 40h (write) to port 99h.

## Result

**FAIL — bank isolation not demonstrated**

- Expected bank 0: `10 11 12 13 14 15 16 17`
- Expected bank 2: `80 81 82 83 84 85 86 87`
- Observed bank 0: `80 81 82 83 84 85 86 87`
- Observed bank 2: `80 81 82 83 84 85 86 87`

Raw result block:

`A5 5A 80 81 82 83 84 85 86 87 80 81 82 83 84 85 86 87`

- ROM SHA-256: `48153d1149e4369d92103140a386497cef1205e9b8c4e10530f9a33b095ad130`
- Result block SHA-256: `8b53e03671d78109cb8854fb1cb05084c3dc5d38a41f656a63064484dbc10289`
- Raw result: [vram_bank_isolation_openmsx21.txt](vram_bank_isolation_openmsx21.txt)

## Interpretation

The current test does not establish whether the failure is in:
- C data-port access through `z80_outp` / `z80_inp`;
- VDP read-ahead behavior across R#14 changes;
- an interaction between the control-port sequence and the data-port wrappers;
- or the test harness itself.

Because R#14 and the pointer are selected with explicit assembly, this result cannot be attributed solely to the 32-bit address arithmetic in `sms2msx_vdp_set_vram_address()`.

This is a regression blocker for using the C backend to access multiple VRAM banks. Do not use the current C API for banked atlas/page transfers until the cause is isolated.

## Next discriminating tests

1. Repeat the same test with both data writes and reads performed by direct `OUT (98h),A` / `IN A,(98h)` assembly.
2. Keep the assembly writes but read back with the C wrapper, then reverse the combination.
3. Capture VDP R#14 after each bank selection and compare with the direct assembly reference probe v3.
4. Test pointer reprogramming once per block and once per byte, with and without an initial read.
5. Only then decide whether to change the C port wrappers, pointer setup, or read pipeline handling.
