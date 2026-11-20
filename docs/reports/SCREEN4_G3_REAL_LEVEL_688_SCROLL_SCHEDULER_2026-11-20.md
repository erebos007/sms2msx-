# SMS2MSX — Level01 real-world 688-pixel SCREEN4/G3 scheduler validation

Date: 2026-11-20. Starting remote `main`: `bd81b700c364ba3ad7fe1d6f88abec9a125f42fc`.

## Objective and existing baseline

Integrate **actual Penguin Land Round 01 converted PNT world** (32x110 = 3,520 bytes), the validated 32x32 PNT ring, R#23 one-pixel-per-frame scroll, one Sprite Mode 2 actor, the bounded dirty-tile queue and the 32-frame overflow recovery state machine into **one** ROM, not just the former synthetic 35-frame scheduler smoke. No original engine source was changed. No original SMS terrain physics is inferred from visual tile IDs.

Inputs are solely repository-tracked `games/PenguinLand/assets/Level1_V9938_runtime_assets_v1.zip.b64` and `games/PenguinLand/assets/level01_sms_cram.bin.b64` with existing packers. The latter is decoded into a local, ignored 16-byte binary with SHA-256 `30db728f6575e9a326f1935e823dd683c7666f45eedcc9399b01315ac9e89acd`. Resulting **real world PNT** SHA-256: `181616570a187a47184ee5ed417b5df662d0aa5a378569a672a42ca531844ed4` (3,520 bytes). No ROM copyrighted original SMS image is published.

## Decision tree and controlled experiment

The new test `tests/vdp/screen4_g3_real_world_scheduler_probe.c` derives the renderer setup from the existing four-sector SCREEN4/G3 experiment:
1. Copy 3,520-byte real PNT to mutable WORLD RAM. Initialize patterns, color tables, palette, 1,024-byte ring and sprite.
2. Advance the camera 688 **scroll pixels**, normally one per frame; only when crossing a tile boundary, schedule the new 32-byte world row via `pl_pnt_frame_scheduler`. Always advance R#23 before the PNT write.
3. Four deterministic test edits on physical frames 12, 14 (same tile changed twice), 35 (nonresident world row), 100 (resident tile). This drives three resident single-byte PNT uploads over the whole run; the nonresident edit is eventually picked up by row streaming. This is an intentional synthetic rendering test, **not evidence of SMS breakability or player physics**.
4. On frame 320, edit 17 distinct currently resident tiles. The 16-entry dirty queue saturates and latches `needs_resync`. Freeze camera for 32 frames while replaying the whole ring, one 32-byte `OTIR` row per VBlank. Commit each upload and clear the overflow latch only after 32 successful transfers. Resume the original pixel progression.
5. Each frame, sample V9938 S#2 bit 6 (VR) after PNT and SAT X updates. At completion verify **all 1,024 bytes** of the physical ring against the mutated real-world map; verify SAT X readback; emit a 24-byte result in MSX RAM at C000h.

The independent native host test `tests/test_penguinland_real_level_scheduler.py` re-packs the original tracked source assets into temporary files, verifies the exact real-world PNT SHA-256, compiles and executes the **actual** scheduling C modules with GCC `-std=c99 -Wall -Wextra -Werror -fsanitize=undefined`, and checks ring consistency on 690 fully settled states across the run. It also checks the recovery frame count and no scroll jump. No toolchain or emulator is needed for this test.

## Observations — pinned z88dk 2.5 / openMSX 22.0

- Machine: C-BIOS MSX2, V9938, 128 KiB VRAM, 64 KiB RAM.
- ROM subtype: ROM2, exactly **16,384 bytes**.
- Camera: **688 pixel advances** over **720 physical VBlank frames** (32 overflow-recovery frames with camera frozen), top world row at completion **86**.
- **86/86** world row replacements, **3** single-tile PNT updates, **32/32** full-ring recovery transfers, **21** accepted synthetic world edits.
- S#2 VR high at both checkpoints: **720/720** after PNT work and **720/720** after Sprite Mode 2 SAT X update.
- Complete final 32x32 ring VRAM readback: **0 discrepancies** against the mutated actual 32x110 WORLD.
- Dirty queue empty; `needs_resync` cleared; recovery inactive; final SAT X=112 and readback exact.
- Exact 24-byte result: `a55a0000b002d00256032015d002d0025600000070cb0000`.
- ROM SHA-256: `dfb6ec68b83da15a599add93b5bdfde6c1015469b52ecff5ce0fe3092c38587d`.
- Result SHA-256: `e40cd5484d9f7e0b290faa0eef9ed82dda204f27cbd4c64bdeafb82209640bdb`.
- Full emulator-independent local suite: **46/46 PASS**. Baseline source and prior ROM probes were unchanged, avoiding redundant regression campaigns.

### Target bank headroom

z88dk reports **309 bytes free in the single 16 KiB ROM bank** for this integrated diagnostic. It reports 12,654 bytes available RAM ignoring the stack. The current bank therefore does **not** have credible room for substantial player/egg/Cameel gameplay code. This is measured linker output, not a conclusion that the MSX2 lacks RAM or that the final port must remain a 16 KiB ROM. Next architecture decision should explicitly consider a larger cartridge layout / bank switching, asset relocation, or alternative code/data placement, with a testable memory-map plan before adding gameplay.

### Limitations

- `S#2.VR` high at sampled checkpoints is evidence that updates finished within the VDP's vertical border/blank interval *in openMSX*. It is **not** a CPU T-state measurement, margin bound, or guarantee across physical MSX2s.
- The experiment uses synthetic tile changes to stress the renderer. It does not reproduce Penguin Land digging rules, authentic collision categories, egg physics, Cameel behavior or player controls. Sprite test has only moving SAT X, not actor animation/collision integration.
- During the 32-frame recovery, partially rebuilt ring content may be visible; display hiding/transition policy for a production ROM remains TBD.
- Four-sector G3 and Sprite Mode 2 are still emulator-validated; retain one targeted Panasonic A1-WSX hardware acceptance test after representative gameplay is integrated.
- Full pinned DevLab bootstrap encountered an unrelated host-specific issue in broad z88dk `build.sh`: its MSX build attempted a nonexistent target named after the container hostname `chatgpt-prod-5p4`. The **pinned source-tree z88dk binaries**, correct config and the openMSX 22.0 archive were nevertheless usable to compile/run this exact ROM. No GitHub Actions triggered.

## Reproduction

```sh
# From repo root, with pinned devkit available:
sh devlab/validate-local.sh
export Z88DK_HOME="$PWD/.tools/build/z88dk-src/z88dk"
export ZCCCFG="$Z88DK_HOME/lib/config"
export PATH="$Z88DK_HOME/bin:$PATH"
# If using the unpacked openMSX distro instead of the fully installed prefix:
# export OPENMSX_HOME="$PWD/.tools/openmsx-extract/openmsx-22.0-linux-x86_64-bin"
# export OPENMSX_SYSTEM_DATA="$OPENMSX_HOME/share"
sh tools/run-screen4-g3-real-world-scheduler-probe.sh
```

Primary source/build hashes are in `SHA256SUMS.txt` of the corresponding incremental handoff archive. The remote Git blob SHA-1 for each of the four new test files was independently checked against the local tested file.

## Next high-value milestone

1. **Resolve ROM occupancy**: design, build and measure an MSX2-compatible ROM banked layout or relocate assets so integrated actor and gameplay code fit safely, without disturbing current G3 addressing and 128 KiB VRAM layout.
2. Source-derive actual SMS terrain flags and collision/digging triggers (from disassembly/trace), not converted pattern indices; build a verified behavior table.
3. Integrate player/egg movement, 0BEEh actor interaction and the 2048-frame Cameel anti-idle timer into deterministic gameplay, using the proven PNT mutation scheduler.
4. Validate the resulting interactive POC in openMSX; plan exactly one targeted physical Panasonic A1-WSX check.
