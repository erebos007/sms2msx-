# SMS2MSX — MegaROM G3 graphics + mutable Level01 + recovery scheduler

Date of report: 2026-11-21 (session continued from 2026-11-20). Base remote `main`: `a89dcc03a971bd795b84805bcb1296d7e06c53d4`.

## Objective, baseline, decision tree

A 128 KiB ASCII8/ASCII16 MegaROM had passed the **bank3 read-only PNT row → 32-byte RAM → VBlank OTIR** test over 688 scroll pixels. Its limitation was that actual graphical patterns/colors, mutable terrain and the dirty-ring recovery scheduler were not combined.

The controlled sequence was:
1. Add actual G3 graphics source in bank3, stage 16-byte chunks to RAM, initialize SCREEN4/G3 VRAM while blank, then retain the proven 688-frame ROM streamer. Validate 8 sectors (4 pattern and 4 color sections), each 720 bytes, plus 1024 PNT ring.
2. Only after step 1, add a one-time 3520-byte ROM→RAM world copy; keep original ROM assets immutable and let the existing world collision, dirty queue and PNT frame scheduler use the mutable RAM map. Trigger 17 synthetic edits to exceed 16-entry queue, then finish 32-frame recovery.
3. Run two mapper profiles independently under openMSX 22.0 C-BIOS MSX2 (64 KiB RAM, V9938 with 128 KiB VRAM) with forced ROM types, save SHA-256/ROM/results and track negative controls.
4. Preserve original ROM2 and earlier MegaROM probes; do not replace known-good tests.

Penguin Land has **NO HUD** and no R#19 split. Full-screen R#23 only.

## New reproducible sources

**G3 graphics test**:
- `tools/mapper/generate_level01_g3_bank3.py`: packs already converted and source-tracked Level01 3520-byte PNT, 2160-byte patterns and 2160-byte colors as `#pragma bank 3` constants, plus C `__banked` staging functions `sms_banked_stage_row()`, `sms_banked_stage_gfx()`. Real PNT SHA-256 check `181616570a187a47184ee5ed417b5df662d0aa5a378569a672a42ca531844ed4`.
- `tests/vdp/screen4_g3_megarom_gfx_probe.c`: four-sector pattern/color upload into VRAM 2000h–3FFFh / 6000h–7FFFh, V9938 palette upload, SAT, 688 R#23 steps, 86 OTIR lines, and VRAM readback for 5760 graphics bytes + 1024 PNT bytes.
- `tests/vdp/capture_megarom_gfx_probe.tcl` and `tools/mapper/run_level01_banked_g3_graphics.sh`: reconstruct Level01 assets from tracked Base64 ZIP and CRAM file, build both real 128 KiB z88dk 2.5 linked ROMs, use `-romtype ASCII8/ASCII16`, inspect exact 21-byte RAM result. Stage transfers are outside VBlank. The CRT/libraries remain in always-visible bank0.

**Mutable-world / full frame-scheduler test**:
- `tools/mapper/generate_level01_g3_mutable_bank3.py`: extends the same reproducible bank3 generator with `sms_banked_copy_world(dst)`, which initializes the authoritative **3520-byte writable world array in RAM exactly once at startup**. This preserves the previously tested dirty-queue's mutable-world contract, rather than introducing a premature sparse overlay.
- `tests/vdp/screen4_g3_megarom_mutable_scheduler_probe.c`: adapted original ROM2 real-level test; the real G3 palette/patterns/colors are staged from ROM bank3, the PNT initialization reads RAM world, and the prior `world_collision`, `pnt_dirty_queue`, `pnt_ring_recovery`, `pnt_frame_scheduler` modules run unmodified.
- `tests/vdp/capture_megarom_mutable_scheduler.tcl` and `tools/mapper/run_level01_banked_mutable_scheduler.sh`: 24-byte exact-result check, 720 physical frames including recovery, force both mapper types.

All eight new repo files were checked against their locally executed source versions via Git blob SHA-1. The generated bank3 mutable C source was regenerated independently and compared **byte-for-byte** with the original compiled source.

## Actual observations

| Control | Banked G3 graphics, ASCII8 / ASCII16 | Mutable+recovery, ASCII8 / ASCII16 |
|---|---|---|
| z88dk-linked ROM length | 131072 / 131072 | 131072 / 131072 |
| R#23 pixel advances | 688 / 688 | 688 / 688 |
| Physical frames | 688 / 688 | 720 / 720 |
| 32-byte streamed PNT rows | 86 / 86 | 86 / 86 |
| Single-tile dirty uploads | not exercised | 3 / 3 |
| Recovery full PNT row uploads | not exercised | 32 / 32 |
| S#2 VR after PNT and SAT | 688/688 each | 720/720 each |
| 1024-byte final PNT ring readback | 0 mismatch | 0 mismatch |
| Four G3 pattern+color section readback, 5760 bytes | 0 mismatch | previously validated by separate graphics ROM, not re-read here |
| End-of-test queue | N/A | empty, overflow latch clear |

**21-byte G3 result (both mappers)**: `a55a0000b00256b002b00274da0000470000000000`.

**24-byte mutable result (both mappers)**: `a55a0000b002d00256032015d002d0025600000070cb0000`.

Physical VBlank frames differ from camera pixel changes because the mutable ROM freezes camera during 32 recovery frames. The synthetic edits are renderer tests, **not original SMS terrain destruction behavior**. The moving SAT X diagnostic is not game-accurate actor motion.

### SHA-256

| Artifact | SHA-256 |
|---|---|
| G3 ASCII8 ROM | `34a6e0f717e80f7b571cea0bf194b1230443031e113d4f775aaab68662d8d909` |
| G3 ASCII16 ROM | `575d9222e667d95074e8e268e1350b9b8a8f7c290d178c67bc7765fd3a69bfe1` |
| G3 21-byte result (both) | `b191fc1ed966f87ab5cfd77de4cd6a642ffb2f167c340bb5fe015a920cbd44d6` |
| Mutable ASCII8 ROM | `fb4a44a2b92db0a69c92b626d58964599140be462c4cd7fdb7febae0fa6455d3` |
| Mutable ASCII16 ROM | `224e67ca4e0c0a546afb30924c3b101e63f0f6130f944feed612543de4c158f5` |
| Mutable 24-byte result (both) | `e40cd5484d9f7e0b290faa0eef9ed82dda204f27cbd4c64bdeafb82209640bdb` |
| Source world PNT 3520 bytes | `181616570a187a47184ee5ed417b5df662d0aa5a378569a672a42ca531844ed4` |
| Source patterns 2160 bytes | `b29b737f581f1a260e68c71d331ec7f7ed2ae1b0ceb96dd287a2ab3dcf3dbd42` |
| Source colors 2160 bytes | `099c20f4d633ec94d1564b95fa7fe25fc8fff10870b4b68a4e25b49f32762b3b` |

The graphics result contains extra fields for first mismatch address/actual/expected to aid diagnosis. With zero errors these fields remain zero.

## Findings and caveats

- The **first non-instrumented graphics ROM** reported 15 G3 byte mismatches, despite zero PNT mismatches. A minimally instrumented build reported zero mismatches and passed further executions, including a full rebuild from tracked assets. Exact cause of initial 15-byte anomaly **not established**; timing-sensitive reader or diagnostic code generation are possibilities, not confirmed explanations. The current stable instrumented test is an explicit regression target.
- The initial reproducible script failed because the local snapshot lacked the tracked `level01_sms_cram.bin.b64` (present on GitHub with blob `4d28b4f5ed9e43844e361b611280e5e354b427b1`). Restoring those exact bytes reproduced the existing CRAM SHA-256. A separate bootstrap issue from copying C-BIOS files onto themselves was corrected by finding them under `$OPENMSX_HOME/share`. Both scripts then run from the source-tracked input assets.
- Bank3 graphics file contains three **byte-identical 720-byte pattern sections** and likewise three identical 720-byte color sections. The current 4-section G3 uploader uses the first 720 bytes repeatedly, **exactly as in the accepted original renderer test**. Deduplicating these repeated ROM blocks would save 2880 bytes but is deliberately deferred until an independent regression; not yet a change in runtime behavior.
- The full-screen G3 graphics ROM reported ~13.4 KiB free in fixed bank and ~15 KiB available RAM ignoring stack. The mutable + scheduler ASCII8 ROM reported ~9716 bytes free in main bank and ~12513 bytes available RAM ignoring stack. These are linker reports, not proven worst-case stack margin or final gameplay occupancy. The 3520-byte world copy is RAM-resident.
- openMSX S#2.VR after PNT/SAT is a **point-in-time status criterion**, not a CPU cycle budget or proof of cross-MSX2 physical timing. One targeted Panasonic A1-WSX test when a stable interactive build is ready.
- An older monolithic MegaROM implementation failed before full validation. This incremental integration *avoided* that failure by cleanly separating banked source access, staging and writable simulation. Its exact earlier root cause is still undetermined; do not assert it was only the RAM result address.
- Neither current MegaROM executes original SMS player/egg/Cameel game rules. No true SMS collision tile flags, gameplay input or SCC audio are integrated. No GitHub Actions run.

## Reproduction and next steps

```sh
# From repository root with pinned z88dk 2.5 and openMSX 22.0 available:
sh tools/mapper/run_level01_banked_g3_graphics.sh
sh tools/mapper/run_level01_banked_mutable_scheduler.sh
```

Both scripts generate binary assets/ROMs only under ignored `build/megarom-gfx/`, plus `build/screen4-assets/`.

**Next discriminating step**: verify the combined mutable MegaROM also retains all eight 720-byte G3 VRAM sections after 720 frames, or use an independent screenshot comparison. Then test multi-actor sprite SAT raw Y=0xD8 termination and full-screen R#23 wrap (no HUD). After that, source-derived terrain destruction and egg/Cameel gameplay can be integrated with the scheduler, with measured ROM/RAM occupancy and no unnecessary repeated baseline diagnostics.


## Supplemental independent host validation (same session)

The restored local source archive was initially incomplete: `games/PenguinLand/runtime/actor_sim.{c,h}` was missing even though both files are tracked on `main`. Therefore `sh devlab/validate-local.sh` initially failed at GCC invocation (missing files), **not** at a code assertion. The exact GitHub versions were restored, verifying local Git blob hashes `3b4f56cb9bbd7a63895df30f12e24aded89937bb` and `34efca1f5568a802f22c21a9924b41ad1fcfde02`. After restoration, the local suite completed **45/45 PASS**, including the 688-pixel real-level scheduler host regression and all current tests present in this snapshot. `local-validation.log` SHA-256: `81623d9c1c3fb7fbbff0c51b35dfebd0307aeb5be31577997f6a009f052e7a23`. The count pertains to this restored snapshot and should not be treated as an exhaustive comparison with all files in the current remote repository. 
