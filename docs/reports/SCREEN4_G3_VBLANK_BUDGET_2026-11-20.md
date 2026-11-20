# SCREEN4/G3 — VBlank upload and moving SAT timing probe — 2026-11-20

## Objective and scope
Characterize **observable V9938 S#2 VR flag retention** after the vertical R#23 update, the 32-byte PNT row replacement and a moving sprite SAT X update. This is not an absolute CPU-cycle measurement. A high S#2 VR bit indicates the VDP is still in its vertical blank/border interval, not necessarily in the narrower vertical retrace itself. Test on openMSX only; do not generalize blindly to every MSX2 implementation.

## Controlled experiment
- Base: the already validated 32x110 PNT in a 32x32 ring, 688 pixels/frames, 86 row replacements, one 16x16 Sprite Mode 2 actor.
- Compare three row-upload configurations keeping the same build target, assets, scroll cadence, VBlank synchronization and SAT-X update:
  A. Build 32-byte source row and upload using a C loop **after** VBlank.
  B. Build source row after VBlank and upload using Z80 `OTIR`.
  C. Prepare the 32-byte source row **before** `wait_vblank()`, then upload in VBlank using `z80_otir(row_buffer, 0x98, 32)`.
  D. Preparation before VBlank followed by the original per-byte C upload.
- On each frame, sample bit 6 of V9938 status S#2 after VBlank, R#23, the 32-byte row (if applicable), and the SAT X update. Keep interrupts masked during the VDP transaction and restore status selector R#15=0 before enabling interrupts, since the BIOS ISR expects S#0.
- Verify the final 1024-byte PNT ring and sprite SAT Y and X by reading back VRAM. This readback happens only after the scrolling loop.

## Observations — openMSX 22.0, C-BIOS MSX2, V9938, 128 KiB VRAM

| Variant | VR high after R#23 | VR high after 32-byte row (of 86) | VR high after SAT X (of 688) | Ring/actor readback |
|---|---:|---:|---:|---|
| A: prepare in VBlank, C loop | 688 | 0 | 602 | not used as final |
| B: prepare in VBlank, OTIR | 688 | 0 | 602 | not used as final |
| D: preprepare, C loop | 688 | 0 | 602 | not used as final |
| C: preprepare, OTIR | 688 | **86** | **688** | **zero mismatch** |

The fourth variant isolates both factors: **preparation outside the critical window AND block transfer with OTIR are jointly necessary** under this strict VR-retention criterion.

The final probe also updates a moving SAT X position every frame, using X=96+(frame&31); final X=112. World-space SAT Y stays 39. The final 24-byte diagnostic block is `a55a000056b0ffff0000007827b002b002560056b00270c7`, with:
- 13-byte legacy ring/sprite prefix unchanged;
- `vr_start=688`, `vr_after_r23=688`, `vr_after_row=86`, `row_checks=86`, `vr_after_sat=688`;
- final actor X=112, marker C7.

## Reproducible commands
```sh
# Run from repository root, with the existing DevLab environment initialized:
sh tools/run-screen4-g3-vblank-budget-probe.sh
```
This builds the diagnostic ROM from project assets and the backend, then launches openMSX and enforces the exact 24-byte result checks. The 688-frame baseline regression need not be repeated separately: this is a *new* derived diagnostic with additional SAT writes and status samples.

## SHA-256 (final validated variant C)
- ROM2, 16,384 bytes: `bca5129761cf0095641ac9d6f89a505130831f0a755cbe699bb215e596b7f2ff`.
- Result, 24 bytes: `f85ab59c9fa496bc0ce995f2c1d99858c7982059d93f3d93220e88749be3a69f`.

## Interpretation and engineering choice
The experiment **does not measure an exact time in CPU T-states or microseconds**. It tests whether the frame update is still in the V9938 VR interval at selected checkpoints. The exact VR-boundary margins and hardware wait-state behavior are not measured here. This is strong emulator evidence for adopting a *precompute-before-VBlank + OTIR-within-VBlank* row streamer, subject to a focused physical MSX2 test once integrated in production.

`OTIR` is a 21 T-state-per-byte Z80 block I/O instruction for each repeated byte except the final iteration (16 T-states). Thus 32 output bytes require 667 instruction T-states, excluding address setup, calls and VRAM contention. **This is an instruction cost estimate, not the measured whole-frame cost.**

The actor SAT X value is written and read back successfully on each frame, establishing a minimal moving sprite plumbing path; it is not yet a physics/gameplay actor.

## Remaining
1. Integrate this scheduling discipline into the actual SCREEN4/G3 renderer without changing validated asset conversion or hardware register layout.
2. Apply the host-tested provisional actor kernel to game map collisions, then connect player/egg/Cameel state, comparing against SMS observations before claiming physics fidelity.
3. Measure cycle/headroom budget more precisely (openMSX CPU trace/timing instrumentation) and perform one targeted Panasonic A1-WSX validation once the implementation stabilizes.

The historical 39-test suite and other MSX2 machines were not re-run.
