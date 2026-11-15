# Penguin Land Level 1 — CPU scanline streaming validation and runtime extraction

Date: 2026-11-15

## Objective

Validate a second Level 1 rendering path alongside the existing HMMM band scheduler. The CPU-stream path reconstructs one SCREEN 5 scanline from the compact tilemap and packed tile atlas, then transfers the 128-byte line to the V9938 through the data port using Z80 OTIR during active display.

The intent is to provide a higher-throughput alternative for vertical scrolling while retaining the HMMM scheduler as a separately validated implementation.

## Architecture

### Existing HMMM path

- World band height: 16 pixels (two rows of 8x8 tiles).
- Commands per band: 64 HMMM operations.
- Ring: 16 bands / 256 pixels.
- Measured safe pump budget: 4 HMMM commands per VBlank-synchronized call.
- Sustained producer rate: 1 pixel/frame, based on 64 commands per 16-pixel band and four commands per frame.
- The HMMM implementation remains in `runtime/level01_stream.c`.

### CPU scanline path

- SCREEN 5 width: 256 pixels.
- Packed 4-bpp line width: 128 bytes.
- Viewport height: 212 lines.
- Physical ring: 256 lines / 32,768 bytes in VRAM page 0.
- Pattern atlas: 90 packed 8x8 patterns, 32 bytes each, in VRAM page 1 for the HMMM path; the CPU-stream test reads the packed pattern source from ROM.
- Initial prefill: all 256 ring lines, performed with the display blanked.
- Scroll register: V9938 R#23, updated at the VBlank boundary.
- Streaming: after the 44-line ring margin is consumed, synthesize and upload newly needed off-screen rows during active display.
- Transfer primitive: OTIR to VDP data port 98h, 128 bytes per scanline.
- Each frame's upload is bounded by the scroll step (1..4 pixels); the measured cases are 2 and 4 pixels/frame.

The CPU-stream path is game-specific because it directly consumes the Penguin Land compact tilemap and packed pattern data. The OTIR/VDP transfer mechanism may later yield a reusable backend primitive, but no such abstraction is introduced yet.

## Baseline validation before runtime extraction

Source commit: `75a3b360f3cb4d10d9fcb3c808e220b4fb07f2ea`  
ROM Build #109 bis: run `43673880386`  
openMSX Diagnostics #110: run `43673946366`  
Emulator: openMSX 22.0  
Profiles:
- `C-BIOS_MSX2_64K` (normative generic MSX2, 64 KiB main RAM, V9938, 128 KiB VRAM)
- `Sony_HB-F1` (secondary OEM compatibility profile)

Both profile jobs completed successfully. Both used the same ROM SHA-256:

`6ede99a7ec897f8f9f824276753739ede11cec475e092d779d111ad40cd7d359`

Both produced the same 40-byte result-block SHA-256:

`b7f9333f62dce8b6816ca9cade6cb51138eef7af2286c0d3d6432316a2289867`

### Measured scenarios

| Metric | 2 px/frame | 4 px/frame |
|---|---:|---:|
| Scroll distance | 668 px | 668 px |
| Frame steps | 334 | 167 |
| Bytes uploaded per streaming frame | 256 | 512 |
| VBlank/border overruns | 0 | 0 |
| Next-VBlank deadline misses | 0 | 0 |
| Final ring byte mismatches | 0 | 0 |
| Upload completed before next VBlank | Yes | Yes |
| Scenario result | PASS | PASS |

The 2 px/frame scenario is the target case. The 4 px/frame scenario is a stress case. The captured JSON reports both as sustainable. At the time of run #110, the shell runner asserted the 2 px/frame target record; the later integration change strengthens the runner so that both scenarios must pass.

### Completion-marker diagnostic

The result record for the 2 px/frame target was:

`01 00 01 4E 01 00 00`

Interpretation:
- PASS = 1
- overruns = 0
- deadline_clear = 1
- frames = 0x014E = 334
- pixel-byte mismatches = 0

The independent Z80 absolute-address snapshot and C-side predicate evaluation agreed:
- predicate mask = `0x7F`
- target pass snapshot = 1

This resolved the earlier false-negative completion marker in the diagnostic harness. It did not require changing the scanline generation, OTIR loop, or VDP transfer algorithm.

## Runtime extraction

The scanline generator, OTIR routine, ring prefill, VBlank synchronization, R#23 update, active-display upload and deadline check have now been extracted from the standalone benchmark into:

- `games/PenguinLand/runtime/level01_cpu_stream.h`
- `games/PenguinLand/runtime/level01_cpu_stream.c`

The public runtime interface is:
- `penguinland_level01_cpu_stream_init(tilemap, patterns, level_height)`
- `penguinland_level01_cpu_stream_preload()`
- `penguinland_level01_cpu_stream_step(speed)`
- `penguinland_level01_cpu_stream_stop()`
- state queries for scroll position, frame count, deadline overruns and faults.

The CPU-stream benchmark has been refactored to call this runtime module. Its final-ring verifier uses a separate test-side scanline builder. The ROM build script now links the runtime module into the benchmark image. The runner has been strengthened to require PASS, zero overruns, zero mismatches, a clear deadline and the expected frame count for both 2 and 4 px/frame.

**Runtime extraction status:** post-extraction ROM Build and openMSX regression both completed successfully. See the post-extraction validation section below.

## Post-extraction source review

A follow-up code review identified an important prefetch contract: the runtime uploads only the number of rows required by the selected per-frame scroll step. Changing from 2 to 4 pixels/frame in the middle of a run could therefore reveal rows before they have been transferred. The runtime now latches the first selected speed and rejects cadence changes until reinitialization. It also rejects map heights above the actual 880-pixel / 32×110-tile Level 1 asset, preventing a caller from requesting a scan range beyond the tilemap.

These are source-level safeguards. The post-extraction regression subsequently passed on both reference profiles (run #124, detailed below).

## Post-extraction validation (2026-11-15)

Source commit: `45e64120943d2b61013ae9e3333f6a1f4a632cf0`  
ROM Build #123: run `43702747030` — **success**  
openMSX Diagnostics #124: run `43702828951` — **success**  
Emulator: openMSX 22.0

Both diagnostic jobs completed successfully:
- Generic reference: `C-BIOS_MSX2_64K` (64 KiB main RAM, V9938, 128 KiB VRAM).
- OEM compatibility: `Sony_HB-F1`.

The CPU-stream benchmark produced identical ROM and result-block hashes on both profiles:

- ROM SHA-256: `dc1cf91e1a8b555886c135c2ea5eaa60dd3bac8d0123bf5ea32dcf3f840ad869`
- 40-byte result-block SHA-256: `b7f9333f62dce8b6816ca9cade6cb51138eef7af2286c0d3d6432316a2289867`

Both scenarios passed on both profiles:

| Metric | 2 px/frame | 4 px/frame |
|---|---:|---:|
| Scroll distance | 668 px | 668 px |
| Frame steps | 334 | 167 |
| Bytes uploaded per streaming frame | 256 | 512 |
| VBlank/border overruns | 0 | 0 |
| Next-VBlank deadline misses | 0 | 0 |
| Pixel-byte mismatches | 0 | 0 |
| First overrun frame | none | none |
| Scenario result | PASS | PASS |

The runner also reported the target completion snapshot as passed and the stress scenario as passed. The generic profile and Sony HB-F1 therefore agree byte-for-byte on the CPU-stream result record. The same workflow also passed the HMMM vertical-scrolling benchmark on both profiles; the generic profile additionally passed SCREEN 5 / VRAM-bank and page-3 RAM-slot/stack-page regressions.

Evidence:
- ROM Build #123: https://github.com/erebos007/sms2msx-/actions/runs/43702747030
- Diagnostics #124: https://github.com/erebos007/sms2msx-/actions/runs/43702828951

**Interpretation:** the extracted runtime and its two tested scroll cadences are validated against these two openMSX machine configurations. This does not establish physical V9938 timing margins or guarantee 4 px/frame on real hardware.

## CI orchestration note

Diagnostics #123 failed because its corresponding ROM Build #122 had been cancelled, leaving no ROM artifact to download. This was a workflow orchestration failure, not a runtime regression. Diagnostics #124 subsequently consumed successful ROM Build #123 and passed.

The diagnostics workflow should therefore gate `workflow_run` jobs on the upstream ROM Build conclusion being `success`. The Sony artifact upload should also explicitly include the CPU-stream benchmark outputs, not only its console log, so the machine-readable result record is retained.

## Operational constraints and risks

1. `penguinland_level01_cpu_stream_step()` is synchronous and owns the VDP timing window: it waits for a fresh VBlank, writes R#23, waits for active display, then performs the bounded OTIR transfer. The game loop must not concurrently access the VDP or change the VDP status-register selection from an interrupt handler during this call.
2. The runtime expects SCREEN 5, 128 KiB VRAM with the ring in page 0, and a compact 32x110 tilemap with a 90-pattern packed atlas.
3. The ring prefill is 32 KiB and is performed while the display is blank.
4. The current API supports scroll steps of 1..4 pixels. The 2 and 4 px/frame cases are the measured cases; no performance claim is made for physical MSX2 hardware.
5. The CPU-stream module is not yet connected to a complete playable game loop. There is no integrated player/camera policy, collision, sprite composition, gameplay update or audio timing.
6. The existing HMMM scheduler remains intact. Selecting between HMMM and CPU-stream should be based on end-to-end game requirements and hardware measurements, not only this isolated scrolling benchmark.

## Next development steps

1. Inspect the existing game loop, input handling, camera/player state, sprite composition, collision and audio scheduling before integrating the CPU-stream API.
2. Define an explicit frame-ordering contract: no concurrent VDP access or status-register selection changes while `penguinland_level01_cpu_stream_step()` owns the VDP timing window.
3. Integrate camera movement at a fixed cadence (start with 2 px/frame), retaining the HMMM path as a fallback until end-to-end gameplay comparison is available.
4. Validate the integrated game on both openMSX profiles, then measure timing on physical MSX2/V9938 hardware before making hardware performance guarantees.
