# SMS2MSX — First real 128 KiB ASCII8 / ASCII16 mapper probes

Date: 2026-11-20. Starting `main`: `b04512f8884337da14536611b781b789fcd56823`.

## Objective and test decision

Confirm actual Z80-visible **128 KiB cartridge banking**, not merely linker support claims, before moving the SCREEN4/G3 renderer away from its crowded 16 KiB ROM2 diagnostic. Audio and SCC are out of scope.

1. Build two independent 131072-byte ROM images, with a standard cartridge `AB` header at 4000h, INIT at 4010h, and code occupying the first physical 8 KiB segment.
2. Bootstrap maps the cartridge slot into CPU page 2 (8000h–BFFFh), via standard BIOS RSLREG (0138h), EXPTBL/SLTTBL and ENASLT (0024h). This is **MSX slot selection**, separate from mapper bank selection.
3. ASCII8: select bank `i` at 8000h–9FFFh via CPU write to 7000h and bank `15-i` at A000h–BFFFh via 7800h; read 9000h and B000h to prove the windows select **different 8 KiB segments simultaneously**.
4. ASCII16: select each 16 KiB bank `i=0..7` via 7000h and read 9000h/B000h to verify both physical 8 KiB halves of that bank.
5. Record all observed bytes in RAM, then independently inspect the 38-byte result via openMSX Tcl. **Force** `-romtype ASCII8` or `-romtype ASCII16`; avoid heuristic ROM detection.

## Build, fixtures and negative-control lesson

- `tools/mapper/build_mapper_smoke.py`: generates a readable Z80 assembly listing per mapper and assembles with the **existing** z88dk 2.5 `z80asm`. Assembled bootstrap size: ASCII8 **705 bytes**, ASCII16 **361 bytes**. These are small bank-hardware test programs, **not** z88dk C MegaROM linker integration.
- All 16 physical 8 KiB segments have a unique byte `A0h+segment` at **segment offset 1000h**. This location is chosen outside the executable bootstrap.
- Initial exploratory build accidentally put the signature at segment offset 0100h, where the bank-0 bootstrap overwrote it. It returned 2/1 false mismatches. This test-fixture mistake was diagnosed and corrected; this is **not a mapper implementation defect**.
- `tools/mapper/capture_mapper.tcl` reads status C000h..C005h and 32 signature bytes C020h..C03Fh.
- `tools/mapper/run_mapper_smoke.sh` reuses pinned DevLab z80asm, openMSX 22.0/C-BIOS assets and verifies binary lengths, headers, status and expected bytes.
- The test does not assume C-BIOS-specific static page-2 mapping: it actively uses the standard slot selection sequence.

## Verified results (openMSX 22.0, C-BIOS MSX2, V9938, 128 KiB VRAM)

| Property | ASCII8 | ASCII16 |
|---|---:|---:|
| ROM size | 131,072 bytes | 131,072 bytes |
| Physical 8 KiB segments | 16 | 16 |
| Logical bank selections exercised | 16 | 8 |
| Signature reads | **32/32 PASS** | **16/16 PASS** |
| Mismatch counter | **0** | **0** |
| Bootstrap bytes | 705 | 361 |
| Forced type | `ASCII8` | `ASCII16` |
| Result prefix | `A5 5A 00 08 10 D2` | `A5 5A 00 10 08 D2` |

### SHA-256 verified locally

| Artifact | SHA-256 |
|---|---|
| ASCII8 128KiB ROM | `6b6650f3f5c824b60d4ddfda82303b87d174db0978494e5678b0d7abfd7828b5` |
| ASCII16 128KiB ROM | `ca04217b02fda768349041fc09c57a94e59faa84b788b59c809f7650ef55f06d` |
| ASCII8 38-byte RAM capture | `92779d50cfe7cff71d85568a5bfc4587c1f42ef4fc4bf41e1bf27e5ea05d789c` |
| ASCII16 38-byte RAM capture | `96f4d22feb0138bcd1660cf71d87de3458fc5952f74fbe987e76b0bbb2828e36` |

Expected ASCII8 signature series: `A0 AF A1 AE A2 AD A3 AC A4 AB A5 AA A6 A9 A7 A8 A8 A7 A9 A6 AA A5 AB A4 AC A3 AD A2 AE A1 AF A0`.

Expected ASCII16 signature series: `A0 A1 A2 A3 A4 A5 A6 A7 A8 A9 AA AB AC AD AE AF`.

Test was re-run using the final published source layout. Three GitHub blob SHA-1 IDs were independently matched byte-for-byte against local files:
- `build_mapper_smoke.py`: `f54a3f2ea77767740dd89dbefe8129bf01c21f6a`
- `capture_mapper.tcl`: `0ef7cca287df69d93e260b2ce8e1f3f11d7caf75`
- `run_mapper_smoke.sh`: `34734af41f3b59ed6fec6f9f6fc722834df33c09`

## Reproduction

From repository root with existing DevLab:

```sh
sh tools/mapper/run_mapper_smoke.sh
```

The command uses the pinned source-built z80asm if the installed prefix is absent, plus the existing unpacked openMSX 22.0 runtime. It creates `build/msx-megarom-mappers` locally, with ROMs, assembly listings, emulator logs and RAM captures. These generated artifacts must **not** be committed to the source repository.

## Interpretation and stopping conditions

**Established (high confidence for this emulator profile):**
- MSX cartridge INIT and the conventional expanded-slot-safe ENASLT page-2 selection work.
- ASCII8 can select both upper independent 8 KiB data windows simultaneously and read every segment.
- ASCII16 can select eight 16 KiB banks and read both halves of each.
- Either mapper can represent a 128 KiB cartridge; **ASCII16 does not add ROM capacity** at equal ROM size.

**Not established by this test:**
- z88dk C linker and banked functions; this experiment uses its **Z80 assembler only**.
- The exact fixed-bank occupancy of the full Penguin Land renderer: the 16 KiB ROM2 test has only 309 bytes free, and the ASCII8 executable resident bank budget may be just 8 KiB if bank 4000h–5FFFh is permanently pinned.
- Multi-bank code calls, mapper ISR safety, graphical asset placement, SCC sound or physical hardware compatibility.
- The current SMS2MSX VRAM/SAT code has not been linked to these 128 KiB test ROMs.

## Next decision tree

1. Build a minimal **z88dk C MegaROM** (ASCII8 vs ASCII16), run cross-bank call/data read and audit fixed-bank/RAM/stack placement. If z88dk's documented `-subtype=rom` mapper model does not support our desired 8 KiB split, consider a custom linker/assembly layout or MSXgl per-game profile, rather than claiming an unsupported flag works.
2. Move Level01 graphics patterns and the 3,520-byte world PNT into ROM banks. Keep the ISR/VDP scheduler in always-visible code and stage 32-byte PNT/SAT payloads in RAM before VBlank.
3. Re-run the meaningful full 688-pixel streaming test **only after** the banked renderer changes, checking hash/VR status and 1,024-byte VRAM ring readback.
4. Build separate R#23/SAT Y=0xD8/hud split raster test before multi-sprite gameplay; do not assume the untested formula is exact.
5. Sound/SCC and parallax remain deferred. Physical Panasonic A1-WSX: one targeted integrated ROM acceptance later, not a hardware matrix.

No GitHub Actions were triggered.
