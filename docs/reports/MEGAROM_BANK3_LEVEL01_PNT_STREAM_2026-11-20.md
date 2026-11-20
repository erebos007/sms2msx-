# SMS2MSX — True Level01 bank-3 ROM → RAM → SCREEN4 PNT streaming

**Date:** 2026-11-20  
**Branch:** GitHub `main`. **Baseline at start:** `bd1585f6f8681e4982a152541f360edb8e2493f3`.  
**Scope:** source-derived 32×110 Level01 PNT in a genuine 128 KiB ROM, 688 pixel-level R#23 updates, VBlank-limited row uploads and exact ring VRAM readback. **Not an interactive game, complete visual renderer, or mutation/recovery integration.**

## Prior evidence and objective

Earlier proofs confirmed genuine z88dk 2.5 `__banked` C calls across banks 0–7 and the real 3,520-byte Level01 visual PNT in ROM bank 3, verified by CRC-16/CCITT-FALSE EAD4h. The standalone 16 KiB ROM2 renderer, meanwhile, had already passed the real 688-pixel + dirty-tile + 32-frame overflow stress test. The present test crosses their previously untested boundary: a banked Level01 row accessor preparing a **32-byte RAM buffer** before VBlank and feeding the SCREEN4/G3 PNT physical ring.

Penguin Land has **no HUD**. This test does not install R#19 and uses a single full-screen R#23.

## New committed fixtures

- `tools/mapper/generate_level01_row_bank.py`: reads only the **tracked** `games/PenguinLand/assets/Level1_V9938_runtime_assets_v1.zip.b64`, validates all 3,520 pattern indices, checks the exact world SHA-256 `181616570a187a47184ee5ed417b5df662d0aa5a378569a672a42ca531844ed4`, emits a reproducible C array in `#pragma bank 3` plus `sms_banked_stage_row()`.
- `tests/vdp/screen4_g3_megarom_row_probe.c`: pinned main code and 32-byte `row_buffer` in RAM; a `__banked` function in bank 3 reads the selected world row into RAM before VBlank. Initializes 32 ring rows, then advances R#23 by one pixel on **688 frames**, uploading only the 86 incoming 32-byte rows with `z80_otir`. Keeps a synthetic sprite SAT X write, restores VDP R#15 before enabling interrupts. Then reads 1,024 ring bytes into RAM and compares them against 32 freshly staged bank-3 world rows (86–117; out-of-map rows 110–117 zero-filled).
- `tests/vdp/capture_megarom_row_probe.tcl`: openMSX RAM capture at D800h (13 bytes); speed setting is an emulator execution-speed convenience, not a change in VDP relative timings.
- `tools/mapper/run_level01_banked_row_stream.sh`: rebuilds ASCII8 and ASCII16 with `zcc +msx -subtype=rom -pragma-define:MAPPER_...` and six tiny populated sections in banks 1,2,4,5,6,7 to ensure a **genuinely linker-built 131,072-byte image**; forces mapper ROM type in openMSX 22.0 and verifies the exact result.

All four GitHub blob SHA-1 IDs were checked **byte-for-byte** against the local tested originals. They are independent of the existing 16 KiB baseline and leave existing gameplay/runtime sources unchanged.

## Observations

Target: C-BIOS MSX2 64K, V9938 128 KiB VRAM, openMSX 22.0, pinned z88dk 2.5.

| Property | ASCII8 | ASCII16 |
|---|---:|---:|
| Linker-built ROM | 131,072 bytes | 131,072 bytes |
| Bank-3 code + 3,520-byte world | PASS | PASS |
| VDP R#23 pixel advances | 688 | 688 |
| Banked staging + PNT row OTIR | **86/86** | **86/86** |
| S#2 VR after PNT checkpoint | **688/688** | **688/688** |
| S#2 VR after SAT X update | **688/688** | **688/688** |
| Final 1,024-byte physical PNT ring | **0 mismatches** | **0 mismatches** |
| Final synthetic SAT X | 116 | 116 |
| Available main bank in this **small diagnostic** | about 14.2 KiB | about 14.2 KiB |

Both output the identical 13-byte result **`a55a0000b00256b002b00274da`**:
- `A5 5A`: signature / zero mismatch.
- `B0 02`: 688 scroll pixels.
- `56`: 86 streamed rows.
- `B0 02` twice: 688/688 S#2.VR after PNT and after SAT.
- `74`: SAT X = 116.
- `DA`: final marker.

### SHA-256

| Artifact | SHA-256 |
|---|---|
| ASCII8 128 KiB ROM | `6ecc19dd7e016d9d350fd65e152a414560c75a3c7105d1e31287fb2cae7fab59` |
| ASCII16 128 KiB ROM | `a7baff5b985a6432aef442bdc05c2f2694e19c18d8f753ad14707d9aae235f5b` |
| Both 13-byte results | `3d4bd8c254054656fa90aa5656b7591640058b851ad0c79615eba67c02a9f446` |
| Real Level01 3,520-byte world | `181616570a187a47184ee5ed417b5df662d0aa5a378569a672a42ca531844ed4` |

## Negative controls, observations vs interpretation

1. The **first monolithic** attempt mechanically adapted the old 16 KiB real-world streamer and frame scheduler into a 128 KiB mapped ROM. It linked (128 KiB; approximately 3.6 KiB free in its fixed main bank) but repeatedly failed to publish a finished result under openMSX. Code reached banked code intermittently; startup/VDP integration was not stable. The precise cause was **not established**. Moving the result buffer to D800h did not resolve this. Do **not** label it a verified world-copy or mapper bug.
2. A **minimal** bank-3 full-map-copy test with 3,520 bytes in ROM and 3,520 writable RAM bytes passed (`A5 01 02 04`), so raw `__banked` access and RAM copies are not categorically broken.
3. A stripped SCREEN4 PNT row-streaming ROM then passed, proving the path in isolation. The first 86-frame row-only test passed; the extended **688-frame** probe and full ring readback passed on both mapper types.
4. A result showed `B1 02` (689) when reporting the for-loop variable **after** the final iteration; this was a fixture off-by-one, corrected to report `pixel-1` = 688. No VDP data mismatch was observed.

**Interpretation:** bank-3 source staging, full-screen R#23, OTIR and Sprite Mode 2 SAT byte updates can coexist within the tested VBlank checkpoint under both mappers. The original full visual asset renderer and mutable world/dirty queue/overflow recovery are **not yet integrated** into this tested MegaROM. The 14 KiB free figure is not production headroom: it belongs to the reduced diagnostic with no full pattern/color data or gameplay code. S#2 VR is a timing boundary observation, not a CPU T-state or physical-machine margin proof.

## Reproduce

```sh
# From a checkout with the pinned DevLab installed or its variables exported:
sh tools/mapper/run_level01_banked_row_stream.sh
```

The runner generates temporary C source, map files, openMSX logs, two ROMs and exact-result captures under `build/banked-world`. Do not commit generated build outputs. It uses existing C-BIOS machine/ROM files, forces `-romtype ASCII8` or `-romtype ASCII16`, and runs no GitHub Actions. In the offline workspace, toolchain binaries were reused from the reconstructed z88dk 2.5 and openMSX 22.0 paths; the Perl runtime package required by z80asm had been extracted from the existing offline Debian dependencies.

## Next decision tree

1. **Reintroduce real four-sector G3 pattern and color uploads** in the banked ROM, without changing the validated bank-3 row staging. If startup fails, instrument sequential stage markers and BIOS slot state; distinguish fixed-bank capacity/CRT clashes, VDP/interrupt initialization and banked-call state. Do not blindly retry the same failing monolithic version.
2. Once visible graphics pass, add a **writable world copy/overlay**, existing `pnt_frame_scheduler`, queue coalescence and 32-frame overflow recovery; keep bank switching outside VBlank and preserve 688/720-frame readbacks.
3. Benchmark fixed-ROM occupancy, RAM budget and interrupt latency for ASCII8 versus ASCII16. Choose mapper based on measured workload; do not assert ASCII8 is automatically faster.
4. Then integrate source-derived SMS terrain destruction/egg/Cameel, keeping the previously documented **no-HUD** full-screen sprite model. Test `D8h` SAT termination before many actors.
5. One targeted Panasonic A1-WSX physical validation after a representative playable POC, not a broad hardware campaign.

**Confidence:** high for banked row streaming in this emulator profile; untested for physical timing and complete banked gameplay integration.
