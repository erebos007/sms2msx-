# MegaROM ASCII8 / ASCII16 — executing code from switched banks

Date: 2026-11-20. Baseline: `main` `cec8b567434bd0bf9f6ae651baf2a9a9052a9c25`. This test extends the already validated 128 KiB bank **data** signatures and z88dk C CRT bootstrap; it does **not** replace them.

## Goal and discriminating prediction

Earlier 128 KiB probes read bank tags from ROM and booted a tiny C program resident in fixed ROM. Their remaining gap was whether the CPU can **CALL code in a switched bank, RET back to an always-visible bank, and keep a second independent window intact**. Predicted behavior:
- ASCII8: segment `i` at 8000h–9FFFh (write to 7000h), segment `15-i` simultaneously at A000h–BFFFh (write to 7800h), with distinct callable entrypoints at **9000h / B000h**. Each `CALL` returns in A the signature `A0h+physical_segment`.
- ASCII16: bank `i` (write to 7000h) maps physical 8 KiB halves `2i` and `2i+1` at 8000h–9FFFh / A000h–BFFFh; each half has its own callable routine.
- All bank calls use a fixed-address `CALL` from CPU 4000h–5FFFh, then **RET** to the never-switched bootstrap. Memory reads of 9003h and B003h must return identical signatures without a second bank write.
- A return into switched-out code would be dangerous; it is **deliberately not attempted**.

## Implementation

Source:
- `tools/mapper/build_crossbank_exec.py`: deterministic ROM generator emitting compact Z80 bytecode for the AB/INIT bootstrap and all calls. This test does not require a Z80 assembler. The bootstrap includes the previously verified BIOS slot selection through RSLREG/EXPTBL/SLTTBL/ENASLT, then disables interrupts for deterministic memory-window checks. Calls to 9000h/B000h are compared against expected return values. Each bank segment stores `LD A,tag; RET` at offset 1000h, followed by data byte tag at offset 1003h. A zero error counter is written at C002h; status A5 5A 00 and mapper ID at C000h–C004h.
- `tools/mapper/capture_crossbank_exec.tcl`: writes 37 bytes from emulator RAM into result.bin.
- `tools/mapper/run_crossbank_exec_smoke.sh`: rebuilds both ROMs, forces openMSX mapper type and machine profile, checks fixed result bytes and all bank signatures.
- 128 KiB ROM images are generated locally, never added to the source repository.

**Negative test / bug in fixture:** an early generator copied a full 16 KiB zeroed scratch buffer into the final ROM; this *overwrote the callable segment routines*, causing the emulator to execute NOPs instead of a RET. Corrected to copy only the populated bootstrap bytes. This is a test-generator issue, not evidence of a mapper hardware fault. After that fix, tests pass for both mappers.

## Verified observations

Environment: locally restored openMSX 22.0, C-BIOS MSX2 / V9938 / 128 KiB VRAM, explicit `-romtype ASCII8` and `ASCII16`. All CPU bank transitions performed by the emulator's Z80; reads through Tcl only capture post-execution RAM.

| Property | ASCII8 | ASCII16 |
|---|---:|---:|
| Output image size | 131,072 | 131,072 |
| Resident bootstrap code (not including 16-byte header) | 1,021 bytes | 501 bytes |
| Cross-bank CALL/RET results | **32/32** | **16/16** |
| Additional data checks | **32/32** | **16/16** |
| Error counter | **0** | **0** |
| Required tag sequence | `A0 AF A1 AE … AF A0` | `A0 A1 A2 … AE AF` |

The captured buffer is 37 bytes: 5 status bytes + 32 bank result bytes (for ASCII16, unused trailing slots remain zero). Exact results:
- ASCII8: `a55a0008d3a0afa1aea2ada3aca4aba5aaa6a9a7a8a8a7a9a6aaa5aba4aca3ada2aea1afa0`
- ASCII16: `a55a0010d3a0a1a2a3a4a5a6a7a8a9aaabacadaeaf00000000000000000000000000000000`

SHA-256, locally rebuilt and re-run after the fixture fix:

| Artifact | SHA-256 |
|---|---|
| ASCII8 128 KiB | `d331a6d3e88f55bfa58577ea931a4743fdde335049bbb3d1c4a47706bf1dfc67` |
| ASCII16 128 KiB | `ae97848ccd8e83b7bb395a0837a99a176d4cfe6c1ae00c68969bc80c7d17c42e` |
| ASCII8 37-byte result | `94a06f84a2d9818ab9c2e0f4246b05da2e0eb6c7e8eb03ccbd00525e9924d21d` |
| ASCII16 37-byte result | `8b219182ad63569d7dabaf2bc23fa3a993b4cd67f862f5019a074763c2c7e6d9` |

## Interpretation and limits

**High confidence:** both mappers reliably execute Z80 code in the two mapped CPU windows and return to a pinned bootstrap, in openMSX, with distinct upper-bank selections for ASCII8. This now tests executable bank mapping, not only reading ROM tags.

**Not yet demonstrated:** z88dk **C-level banked function annotations and linker**; a manual Z80 machine-code CALL/RET probe is a lower-level proof. Nor has the complete Level01 renderer been relocated into multiple banks or timed with mapper switches; startup code here keeps interrupts disabled and therefore does not establish ISR safety. The first bootstrap resides in the fixed 4000h–5FFFh 8KiB window. Production likely requires **both 4000h–5FFFh and 6000h–7FFFh pinned** for sufficient ISR/renderer code under ASCII8, or a fixed 16KiB window under ASCII16.

The user correctly noted **Penguin Land has no HUD**. Its SCREEN4/G3 renderer is full-screen with one R#23, and the existing world-space SAT positioning has already passed a sprite experiment (world Y=40 → screen Y=120 at 688-pixel scroll). Keep the R#19 HUD split experiment available only as an **optional framework profile**, never a required Penguin Land feature. No new SAT probe ran during this mapper test.

## Reproduction

```sh
sh tools/mapper/run_crossbank_exec_smoke.sh
```

Pass criteria: two 131072-byte images, AB/INIT header, correct distinct bank signature sequences and exact 37-byte capture for each forced mapper. For independent reproducibility the runner uses the existing DevLab/openMSX and the project's C-BIOS MSX2 profile. No GitHub Actions run, no physical hardware touched.

## Next

1. Implement a **z88dk C-linked banked function test** with a proper section map and explicit callable trampoline; ensure ISR/permanent bank safety.
2. Quantify fixed pages occupancy from linker map and move Level01 assets to switchable banks (prefer ASCII8 if 8KiB granularity has practical merit); compare ASCII16 build.
3. Validate the full 688-pixel SCREEN4/G3 streamer with source data relocated to a MegaROM bank (only after layout changes).
4. Test full-screen sprite SAT `D8h` handling and R#23 wrap; do not create HUD split for Penguin Land.
