# Band0 HMMM Byte-Exact Validation — v2

Date: 2026-11-13  
Target: openMSX 21.0, Sony_HB-F1, V9938, SCREEN 5, 128 KiB VRAM.

## Result

**PASS — 64/64 HMMM commands, 2048/2048 destination bytes exact.**

The six tiles that differed in v1 (command indices 30, 31, 32, 33, 62, 63) now match exactly. The previous edge/row-transition mismatch was caused by the incorrect SCREEN 5 R#8 value, not by HMMM coordinate limits or an edge-specific command defect.

## Method

The v1 validation ROM already replaced the BIOS LDIRVM atlas upload with a direct VDP-port uploader and added a CPU-port readback of page 0. The v2 patch adds an R#8 write before the atlas upload:
- R#8 = 08h, so VR=1 selects the 64K-organized DRAM configuration used by the Sony HB-F1.
- R#14 = 2, then VRAM address 0000h; upload the 6144-byte atlas.
- Execute the original 64 HMMM command records.
- Read back 2048 bytes from page 0 through VDP port 98h into RAM C300h.
- Capture C200h markers, C300h..C7FFh page data, and VDP registers through the openMSX debugger.

The expected page-0 image was generated independently from the atlas and the 64 15-byte R#32..R#46 records:
- SCREEN 5 row pitch: 128 bytes.
- Source offset: `(SY - 256 + row) * 128 + SX / 2`.
- Destination offset: `(DY + row) * 128 + DX / 2`.
- Bytes copied per row: `NX / 2`.
- Rows copied: `NY`.

All 2048 destination bytes are covered exactly once by the 64 command rectangles.

Reproduce using:

```sh
sh tools/run-band0-validation.sh
```

By default, the runner expects these local archives:
- `/mnt/data/sms2msx_v11/BAND0_DIRECT_UPLOAD_VALIDATION_v1.zip`
- `/mnt/data/SMS2MSX_PenguinLand_CHECKPOINT_v15_2026-11-12.zip`

Override them with `SMS2MSX_BAND0_ARCHIVE` and `SMS2MSX_CHECKPOINT_ARCHIVE` if stored elsewhere. The copyrighted ROM and atlas assets are not committed to this repository.

## Measurements

| Measurement | Value |
|---|---|
| Completion marker C200h..C202h | 0A 00 00 |
| VDP R#8 | 08h |
| Commands executed | 64 |
| Destination bytes compared | 2048 |
| Mismatches | 0 |
| Expected page-0 SHA-256 | `dd40090c0f75242006aa005bc22256ba55a64286b65dc466f92b398be67e11b2` |
| Actual page-0 SHA-256 | `dd40090c0f75242006aa005bc22256ba55a64286b65dc466f92b398be67e11b2` |
| Patched ROM SHA-256 | `cc302d56c00bdc3b9349ef9fa9811e7213b9ab9ab2e5536e69c727ddfea3cc4a` |
| Atlas SHA-256 | `d11cd2b167b7b2e74bf5b53bbdb9b49d2e9b18c9f1ca35cf5d531775cc6ed61b` |
| Command-table SHA-256 | `a2f39457c7cf0e89a94d4101a5299eb38f276457d5df9ab84037d3f067dd04da` |

The final VDP register capture contains R#8=08h. The test ROM reached its expected completion marker before readback.

## Comparison with v1

The v1 report recorded 184 mismatched bytes, exactly six 32-byte tiles, at commands 30–33 and 62–63. V1 used the old SCREEN 5 setup with R#8=00h. With the corrected R#8=08h, all six tiles and all other destination bytes match the independent reference.

This is strong evidence that the earlier band0 anomalies were consequences of the incorrect VRAM organization setting. It is not evidence of a V9938 edge-coordinate limitation.

## Scope and limitations

- This is an openMSX 21.0 / Sony_HB-F1 emulator result, not a physical HB-F1 measurement.
- It validates this 64-command band0 dataset and this atlas upload/readback path.
- It does not yet validate all 55 level bands, streaming/ring-buffer timing, overlapping HMMM behavior, or the complete game runtime.
