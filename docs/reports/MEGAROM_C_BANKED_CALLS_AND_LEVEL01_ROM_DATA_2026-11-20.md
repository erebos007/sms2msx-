# SMS2MSX — genuine z88dk C banked MegaROM and real Level01 ROM data

**Date:** 2026-11-20  
**Prior validated `main`:** `1d1eef3a51cc4cf568dcacb17c1422a28cd73c4e`  
**Scope:** actual linked C functions in nonzero banks, nested banked C calls, and read-only real Level01 PNT in bank 3. This goes beyond the earlier pure-Z80 probes or 16 KiB C CRT image padded to 128 KiB.

## Environment reconstruction

- Offline pinned source: `sms2msx-devlab-linux-x86_64-2026.11.19`, z88dk **2.5** source and existing openMSX **22.0** binary.
- Full z88dk rebuild was unnecessary. The native `zcc`, `sccz80`, `ucpp`, `appmake`, `copt` and `zpragma` utilities built locally. The z80asm compiler's 6.7 MiB generated `cpu_rules_action.c` exceeded the execution limit at `-O3`; compiling **only this host file** with `clang -O0` and then linking z80asm solved the tool-build bottleneck. The existing offline Debian `libmodern-perl-perl` package was extracted locally and `PERL5LIB` set for the z80asm helper. No downloaded packages or GitHub Actions.
- openMSX: C-BIOS MSX2 64K machine, V9938 128 KiB VRAM, forced `-romtype ASCII8` / `-romtype ASCII16`.

## A. Genuine 128 KiB C MegaROM (all 8 logical 16 KiB banks)

Source: `tests/mapper/c_128k/{banks.h,main.c,bank1.c,...,bank7.c}`.

- Compiled with `zcc +msx -subtype=rom -pragma-define:MAPPER_ASCII8 -create-app -m` and separately `MAPPER_ASCII16`. **Both linker-produced ROMs are exactly 131072 bytes**; no image padding.
- `#pragma bank N` on each bank's C function, with `__banked` prototypes in a common header. Linker map confirms `_sms_bank1` at `$18000`, ..., `_sms_bank7` at `$78000`, in sections `CODE_1` through `CODE_7`. These are *linker physical/virtual composite addresses*, not directly CPU-visible 20-bit addresses.
- The fixed `main()` calls `sms_bank1` which **calls `sms_bank2` (nested banked C call)** and returns to bank 1, then to main. Main calls banks 2, 3, 4, 5, 6, 7 individually and bank 1 again to test restoration.
- The test writes a signature and nine expected output values to RAM C000h. Exact 12-byte result: `a55a002a26292c2f32351900` (8 value writes plus final zero guard; 9 comparisons in fixture text was an earlier imprecise label—there are **8 function-result comparisons**). This passes on both ASCII8 and ASCII16.
- ASCII8 linker reported **15698 bytes free** in its permanent main logical 16 KiB bank; ASCII16 reported **15729 bytes**. These are for the **small test ROM**, not a measurement of the full Penguin Land renderer.
- Test failed initially on sparse use of bank 7 with absent intermediate banks: the z88dk packager emitted a smaller ROM. The test now links at least one C function in *each* bank 1–7 to produce a genuine contiguous 128 KiB image.
- An intermediate test initially reported an expected-value mismatch due to a hand-calculated constant; values were corrected and rechecked against executed C arithmetic, not treated as a mapper error.

| Artifact | SHA-256 |
|---|---|
| ASCII8 C 128KiB ROM | `986b102857632a72970befd9dcc66ce42125d3927e17e5c4b60cfc161b77e30c` |
| ASCII16 C 128KiB ROM | `702f8f39337cf00e9431cda7ecef8f976cf182fe3802dbdfaaea4aff3c1d8bb8` |
| Both 12-byte RAM results | `d172409052befedeab70eda2551c012083d1888a56937fb61c0201107f3881ca` |

Reproduction: `sh tools/mapper/run_banked_c_128k_smoke.sh`.

## B. Actual Level01 world data in switchable ROM bank 3

Source: `tools/mapper/generate_level01_banked_c.py` and `tests/mapper/level01_bank_128k/main.c`. The code generator uses **already tracked** `games/PenguinLand/assets/Level1_V9938_runtime_assets_v1.zip.b64` and extracts `level01_tilemap_v9938_compact.bin`, 7,040 bytes, applying the existing SCREEN4/G3 16-bit tile entry to 8-bit pattern-index conversion.

- Original derived **32×110 = 3,520-byte** PNT has SHA-256 `181616570a187a47184ee5ed417b5df662d0aa5a378569a672a42ca531844ed4` (checked before code generation).
- Generated C file has `#pragma bank 3`, `static const unsigned char level01_world[3520]` and `sms_level01_crc()`, implemented in bank 3 using CRC-16/CCITT-FALSE (initial FFFFh; poly 1021h). Python independent CRC is **EAD4h**.
- Linker `-m` map shows `_level01_world = $3809E`, in **RODATA_3**, and `_sms_level01_crc = $3800C` in **CODE_3** for both mappers. Thus asset bytes are stored in banked ROM, not copied as 3,520 initialized RAM bytes.
- Both genuine 128 KiB C ROMs execute the same nested C bank checks and compute the real level CRC by banked function call. Exact **14-byte** result: `a55a002a26292c2f32351900d4ea`, with zero C-check error counter.

| Artifact | SHA-256 |
|---|---|
| ASCII8 real-Level01 C 128KiB ROM | `ed0248ecf5d7278f99913af415dd31ef0bcaa68424da7a8e194987813d4cabb0` |
| ASCII16 real-Level01 C 128KiB ROM | `c40231378a61087fc64ba953aca93a7a6efefdc8b14872981418cc61fb44abac` |
| Both 14-byte RAM results | `771d883e37a28e83b3b7cd7141bd816721269e1ba839a332b383690c17dc45bf` |

Reproduction: `sh tools/mapper/run_level01_banked_c_128k_smoke.sh`.

## Important technical conclusions and limits

1. **High confidence in openMSX:** actual pinned z88dk C code can execute nested `__banked` calls and restore execution context across bank 0 → bank 1 → bank 2 → bank 1 → bank 0, also call bank 7, for both ASCII8 and ASCII16. This closes the earlier blocker “z88dk banked C linker not yet verified.”
2. **High confidence:** a real 3,520-byte Level01 PNT can be **stored in and read from a switched ROM bank** using C code there. No full 3,520-byte RAM copy is needed for *read-only* content checks.
3. **Not yet established:** banked resource data accessible through a standalone generic ROM bank API; timing of source-bank changes; ISR safety; complete SCREEN4/G3 renderer and 688-pixel streamer executing in an expanded MegaROM.
4. **World mutation design remains open:** Penguin Land modifies bricks. The authoritative level must be writable; options: (A) copy immutable banked PNT into 3,520-byte mutable RAM at level load, or (B) immutable ROM PNT plus a sparse mutated-tile overlay, with careful overflow policy and row streaming. The current dirty queue/recovery assumes a mutable WORLD RAM array. Treat option A as the simpler integration baseline until measured RAM usage forces otherwise.
5. **No HUD in Penguin Land.** The full-screen R#23 sprite model remains; R#19 HUD split is optional for other framework ports.
6. **ROM size:** original SMS 128 KiB is guidance only; linker-produced 128 KiB passes in both mapper variants. Banked z88dk uses paired 8 KiB segments as a **16 KiB logical bank** even under ASCII8. If independently switched 8 KiB windows are required later, a dedicated mapper API should be introduced; do not silently mix with z88dk's automatic banked stack.

## Next sequence

1. Move the actual Level01 **source PNT** from the stand-alone bank-3 CRC diagnostic to a banked asset-accessor feeding a RAM-side 32-byte line staging buffer.
2. Integrate the permanent SCREEN4/G3 VBlank transfer path with the banked renderer layout and rerun the **real 688-pixel scroll** only after that change. The VBlank-critical routine and SAT must be in fixed ROM / RAM, and no bank switch may occur while executing from the switched window.
3. Test memory occupancy and VRAM readback with mutations + overflow recovery, choosing simple 3,520-byte mutable RAM mirror first if available; compare overlay only if memory pressure warrants.
4. Later implement full-screen sprite SAT D8h guard with R#23 sweep, no HUD split; then original SMS terrain and player/egg/Cameel logic.
5. Document exact ROM, result and map hashes. One targeted Panasonic A1-WSX hardware acceptance after representative gameplay is stable, not a multi-machine campaign.

**No GitHub Actions, no hardware intervention; previous unchanged 688-frame baseline not re-run needlessly.**
