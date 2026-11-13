# V9938 VRAM and HMMM Findings

Status date: 2026-11-13  
Evidence base: historical openMSX 21.0 / Sony_HB-F1 runs archived in checkpoint v15 and research journal v28. These results have not yet been rerun in the current session.

## 1. CPU access to VRAM

The V9938 CPU data port is #98 and control/status port is #99. R#14 selects the 16 KiB VRAM bank; the low 14-bit address is loaded through the two-write control sequence. The archived tests returned exact signatures for R#14 banks 0, 1, 2, and 7, plus nontrivial pointers at bank2:0704h and bank0:1700h.

The passing read sequence did not insert a dummy read after setting the read pointer. The variant with a dummy read shifted the returned stream by one byte. This behavior is established for the tested openMSX setup; physical hardware confirmation is still absent.

## 2. SCREEN 5 byte geometry

SCREEN 5 is GRAPHIC 4: 256 dots horizontally, 4 bits per dot, 128 bytes per scanline. The byte address within a page is:

`page_base + y * 128 + floor(x / 2)`

A 8x8-dot tile is 4 bytes per row × 8 rows = 32 bytes. Readback must advance 0x80 bytes per row, not 0x100.

## 3. HMMM coordinate quantization

The Yamaha/ASCII V9938 Technical Data Book (August 1985), §4.3.1–4.3.2, printed pages 62–63, states that in GRAPHIC 4 the least significant bit of SX, DX, and NX is discarded. Coordinates and width are in dots; the transfer unit is a byte.

Consequences:
- Use even SX and DX.
- An effective one-byte transfer requires NX=2 dots; NX=1 is quantized to zero.
- NX=8 dots copies 4 bytes per row.
- DX=240 and DX=248 with NX=8 remain within the 0..255 dot coordinate range.

Primary reference: https://www.bitsavers.org/pdf/yamaha/Yamaha_V9938_MSX-Video_Technical_Data_Book_Aug85.pdf

## 4. Cross-page HMMM result

An archived openMSX test copied an 8x8-dot rectangle from page 1 (SX=8, SY=256) to page 0 (DX=0, DY=32), NX=8, NY=8. The test read 4 bytes from each row on both sides, stepping by 0x80. Result: 32/32 bytes identical.

This validates that specific source-to-destination transfer. It does not validate that the selected source coordinate corresponds to the intended atlas tile.

## 5. Atlas discrepancy

The source readback from bank2:0004h matched a repeated tile pattern at byte-column 8 (pixel X=16) in the software atlas, not byte-column 4 (pixel X=8) originally expected. Because the same 32-byte motif appears at multiple columns, the source's exact provenance remains unresolved.

The following are supported:
- The direct atlas upload readback is byte-identical to the 6144-byte captured upload stream.
- The v4 HMMM source and destination readbacks are byte-identical.
- The relationship between command SX=8 and physical VRAM source bytes is not reconciled.

Do not attribute the mismatch to HMMM, the upload routine, or a coordinate-origin bug until a discriminating probe is run.

## 6. Next discriminating probe

- Fill page 1 at X=0,2,4,6,8,10 on one row with unique byte signatures.
- Read back each signature through the CPU VDP port.
- Execute NX=2, NY=1 HMMM copies from each even X to independent destinations.
- Read back each destination.
- Repeat at X=240 and X=248 and verify all rows with 0x80 stride.
- Then rerun the complete 64-command band0 comparison.

## 7. Related project analysis

The current input abstraction should normalize the six active-low SMS player inputs before the game core consumes them. The original code tracks previous/current/held states in C115h/C113h/C114h respectively. C17Dh behaves as a restart request. Routine 2B96h is a conditional countdown-to-decimal-display service; its semantic unit and call cadence remain unknown. See the recovery point for details.


## 8. Atlas upload and Sony BIOS LDIRVM banking

A new BIOS disassembly shows that the Sony HB-F1 LDIRVM vector 005Ch jumps to 0780h. In its normal path, 0780h calls 07F4h, which writes R#14=0 and programs only the 14-bit address. The runtime branch variables were FCAFh=00h and FAFCh=00h, selecting this path. Thus a 16-bit destination DE=8000h does not select VRAM bank 2; the helper leaves R#14 at zero.

The direct-port atlas upload explicitly sets R#14=2 and uploads 6144 bytes to bank2:0000h. Full readback is byte-identical to the source atlas. A direct-upload HMMM test then copied the expected tile at SX=8/SY=256 to page0 Y=32, 32/32 bytes exact. This resolves the atlas mismatch for the direct-upload path. See [BIOS LDIRVM banking analysis](BIOS_LDIRVM_VRAM_BANKING.md).


## 9. C backend bank-isolation regression

A separate openMSX probe initialized bank0 with 10h..17h and bank2 with 80h..87h. R#14 and the pointer were selected with explicit Z80 assembly; data reads and writes used the current C backend wrappers. Both readbacks returned 80h..87h. The cause is not yet known.

Consequently, the earlier C SCREEN 5 coordinate/HMMM probe is only a partial result and cannot be used to claim independent CPU access to bank0 and bank2. The direct assembly atlas upload and cross-page HMMM test remain valid reference results. See [VRAM bank-isolation probe v1](VRAM_BANK_ISOLATION_C_PROBE_v1.md).


## 10. Direct-assembly bank reference rerun

The archived CPU-port probe v3 was rerun in openMSX 21.0 / Sony_HB-F1. Direct assembly selected R#14 banks 0, 1, 2, and 7, wrote distinct 16-byte signatures at address 0100h, and read all four blocks back exactly. This narrows the C bank-isolation failure to differences in the C/test access path rather than a general inability of the emulator/VDP to distinguish the tested banks. See [direct-assembly reference probe v3](VRAM_BANK_ASM_REFERENCE_v3.md).


## 11. R#8.VR and the 128 KiB HB-F1 bank-aliasing failure

The earlier bank-isolation failure was caused by the SCREEN 5 initialization writing R#8=00h. R#8 bit 3 (VR) selects the installed DRAM organization: VR=0 selects 16K×1/16K×4 organization, while VR=1 selects 64K×1/64K×4 organization. The Yamaha/ASCII Technical Data Book defines this in Part 1, Register Functions, R#8, printed page 4.

The Sony HB-F1 BIOS configuration retains R#8=08h. Controlled openMSX tests showed:
- With the BIOS R#8 setting preserved, banks 0 and 2 return distinct signatures.
- With the previous SCREEN 5 table forcing R#8=00h, both bank reads return the bank2 signature. This also occurs with a fully direct-assembly access sequence.
- With the full SCREEN 5 table corrected to R#8=08h, banks 0 and 2 are independent again.
- The complete production C API test passes with bank0 address 0100h and bank2 address 8100h.

Therefore the C data-port wrappers and read-ahead path were not the cause. The production SCREEN 5 setup now uses R#8=08h for the current Sony HB-F1 128 KiB target. Treat this as a board configuration value, not a universal V9938 constant. See [VRAM bank-isolation root-cause report v2](VRAM_BANK_ISOLATION_C_PROBE_v2.md).


## 12. Full band0 HMMM byte-exact validation after R#8 correction

The complete 64-command band0 sequence was rerun with the corrected SCREEN 5 R#8=08h setting. The test ROM uses the validated direct atlas upload path and captures the 2048-byte page-0 result through the CPU VDP data port.

An independent expected page was generated from the 6144-byte atlas and the 64 15-byte R#32–R#46 records using the SCREEN 5 row pitch of 128 bytes and 4 bytes per 8-dot tile row. The 64 command rectangles cover all 2048 destination bytes exactly once.

Result in openMSX 21.0 / Sony_HB-F1:
- 64 commands executed; completion marker C200h:C202h = 0A 00 00.
- R#8 readback: 08h.
- 2048 bytes compared; zero mismatches.
- Expected and actual page-0 SHA-256: `dd40090c0f75242006aa005bc22256ba55a64286b65dc466f92b398be67e11b2`.
- Patched test ROM SHA-256: `cc302d56c00bdc3b9349ef9fa9811e7213b9ab9ab2e5536e69c727ddfea3cc4a`.

The six tiles that differed in the earlier v1 test (command indices 30–33 and 62–63) now match. This ties the earlier edge/row-transition anomalies to the incorrect R#8.VR configuration, not to an HMMM edge-coordinate defect. Full method, inputs, hashes, and reproduction instructions: [Band0 HMMM validation v2](BAND0_HMMM_VALIDATION_v2.md).
