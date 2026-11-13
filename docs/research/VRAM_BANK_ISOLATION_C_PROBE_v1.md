# VRAM Bank-Isolation Probe — Historical Failure (v1)

Date: 2026-11-13  
Target: openMSX 21.0, Sony_HB-F1, V9938 SCREEN 5.

## Purpose and original result

The initial probe wrote different signatures to R#14 banks 0 and 2, then read both back. Both reads returned the bank 2 signature:

- Expected bank 0: `10 11 12 13 14 15 16 17`
- Expected bank 2: `80 81 82 83 84 85 86 87`
- Observed bank 0: `80 81 82 83 84 85 86 87`
- Observed bank 2: `80 81 82 83 84 85 86 87`

Raw result block:

`A5 5A 80 81 82 83 84 85 86 87 80 81 82 83 84 85 86 87`

- Original ROM SHA-256: `48153d1149e4369d92103140a386497cef1205e9b8c4e10530f9a33b095ad130`
- Original result-block SHA-256: `8b53e03671d78109cb8854fb1cb05084c3dc5d38a41f656a63064484dbc10289`

## Root cause established later

The SCREEN 5 setup used by this test wrote R#8=00h. This cleared R#8 bit 3 (VR), which selects the installed VRAM organization.

The Yamaha/ASCII V9938 Technical Data Book defines R#8.VR as:
- 0: 16K × 1-bit or 16K × 4-bit VRAM organization.
- 1: 64K × 1-bit or 64K × 4-bit VRAM organization.

The Sony HB-F1 BIOS configuration uses R#8=08h. With R#8=00h, the two tested banks aliased in openMSX. The failure was also reproduced with a fully direct-assembly port sequence, so the C data-port wrappers were not the cause.

Correcting the SCREEN 5 table to R#8=08h restored independent bank access through the C backend API. See [root-cause analysis and probe v2](VRAM_BANK_ISOLATION_C_PROBE_v2.md).

The original observation remains valid; the original speculative attribution to C wrappers/read-ahead is superseded.
