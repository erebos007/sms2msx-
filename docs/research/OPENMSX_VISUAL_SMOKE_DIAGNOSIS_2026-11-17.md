# openMSX Visual Smoke Diagnosis — 2026-11-17

## Scope

Investigate why `msx2-tile-sprite-visual-smoke.rom` produced a black screenshot in the openMSX 22.0 CI artifact while the same ROM rendered a full SCREEN 2 pattern mosaic in WebMSX.

## Reproducible inputs

- openMSX archive: `openmsx-22.0-linux-x86_64-bin.zip`
- Archive SHA-256: `25b3ac129a98dc522537100b188f4cea6d494195ce40c9b4321636458e36c26e`
- z88dk source archive SHA-256: `2f82eb4f71d27528f3b1902046bac2f77e7326b4a2d836febe284d32a4ec31f9`
- Bison package: `2:3.8.2+dfsg-1+b2`, SHA-256 `ce6eb1f7aad18850e32d223a68f54bcbe756d74f138c8ec5460ad9d220f4d335`
- Flex package: `2.6.4-8.2+b4`, SHA-256 `75f963765232c356d0a2fb70e780dfa9de2425aca036ec60eefb7fc98a2c905b`
- Source: `tests/vdp/msx2_tile_sprite_visual_smoke.c`
- ROM build command: `zcc +msx -subtype=rom2 -create-app -o msx2-tile-sprite-visual-smoke tests/vdp/msx2_tile_sprite_visual_smoke.c`
- Local ROM SHA-256: `f1b4908564d82bebc418b8f4d8b8cd355d5fdd0bf7651a72cdfdc4f0c7253ce5`

The locally built ROM hash exactly matches the ROM in ROM Build / Diagnostics run #317 (source commit `7fe0fcbb91e0b3c1bcc92db0507b5116ce7a5276`).

## Environment recovery

The openMSX 22.0 archive was extracted and its binary runs in the sandbox. `ldd` reports no missing shared libraries. Xvfb and xauth are present; audio sequencer warnings are expected in this headless environment.

The Debian Bison/Flex packages were unpacked into a user-writable prefix because the sandbox process does not have root privileges; they were not installed into the system package database. A temporary `Modern::Perl` compatibility shim was used for the local build only.

The z88dk host binaries were built. The MSX target libraries were also built. One generated-object path mismatch in the supplied z88dk source tree required copying the generated CP/M Fcntl Z80 objects from `libsrc/target/cpm/fcntl/obj/z80/nodevice/` to the path expected by `libsrc/target/cpm/fcntl/fcntl.lst` (`libsrc/target/cpm/obj/z80/nodevice/fcntl/`). This was a local generated-file workaround; no z88dk source was changed.

## Root cause: capture ran before initialization completed

The original capture script waits a fixed ten seconds:

```tcl
after realtime 10 {
    file mkdir "build/screenshots"
    screenshot -raw "build/screenshots/msx2-tile-sprite-visual-smoke.png"
    exit
}
```

That delay is insufficient in openMSX 22.0 in the sandbox.

A debugger snapshot at approximately 10 seconds showed:

- Z80 PC at `0x41E1`, inside `pattern_row()`.
- VDP R#0 = `0x02`, R#1 = `0x20` (display still blanked), R#2 = `0x06`.
- Pattern/color table writes had begun.
- Name table at VRAM `0x1800` was still zero.

At approximately 20 seconds:

- Z80 PC = `0x44B3`, the final main-loop location.
- VDP R#1 = `0x60` (display-enable bit set; the debugger readback masks the non-readable high bit).
- Name table at VRAM `0x1800` contained the expected generated indices.
- Sprite pattern table at VRAM `0x3800` began with `18 3C 7E DB FF 24 5A A5 ...`.

The program had not failed. It was still generating and writing its SCREEN 2 tables when the fixed-delay screenshot was taken.

The same ROM was then run on the project-owned `C-BIOS_MSX2_64K` profile from `tests/openmsx/machines/C-BIOS_MSX2_64K.xml` (64 KiB main RAM, V9938, 128 KiB VRAM). A state-based Tcl capture waited for:
- R#0 = `0x02`;
- R#1 display-enable bit = 1;
- R#2/R#3/R#4/R#5/R#6 = `06/FF/03/36/07`;
- VRAM name-table marker at `0x1801` = `0x0A`;
- sprite-pattern marker at `0x3800` = `0x18`.

The capture succeeded and showed the full generated SCREEN 2 mosaic. The raw screenshot was 320×240. This confirms the ROM executes and renders on the normative generic MSX2 profile.

## Required test-harness correction

Replace the fixed ten-second delay in `tests/vdp/capture_msx2_tile_sprite_visual_smoke.tcl` with state-based polling of the VDP registers and VRAM markers above, with a finite timeout (60 seconds is sufficient for the observed sandbox run). Capture only after the final state is reached, then exit.

A working local prototype exists in the sandbox as `capture_msx2_tile_sprite_visual_smoke_ready.tcl`; it has not yet been committed to the repository. Keep this change for the next integrated test-harness update so that Actions are not triggered for an isolated exploratory edit.

## WebMSX observations supplied by the user

- `msx2-tile-sprite-visual-smoke.rom`: SCREEN 2 tile/sprite test renders after roughly ten seconds.
- `penguinland-scroll-grouped-bench-real-assets.rom`: level assets render correctly; user reports smooth vertical scrolling.
- `penguinland-scroll-cpu-stream-bench-real-assets.rom`: level assets render correctly; user reports visibly uneven scrolling.
- `screen5-probe.rom`: SCREEN 5 diagnostic screen and 128 KiB VRAM / 128 KiB RAM text are visible in the supplied capture.

These are user-observed WebMSX results. The static captures establish rendering, not frame pacing or exact scrolling cadence.

## Streaming-path distinction

The source confirms two materially different approaches:

1. **Grouped HMMM path** (`level01_stream_grouped.c`): merges horizontally contiguous atlas patterns into V9938 HMMM runs, then schedules at most four HMMM commands per frame. The benchmark expects the 2.0 px/frame case to remain sustainable; 2.25 and 2.5 px/frame are stress cases.
2. **CPU scanline path** (`level01_cpu_stream.c`): builds one or two 128-byte scanlines in C and sends them to VDP port `0x98` with OTIR during active display (256 bytes per frame at 2 px/frame; 512 bytes at 4 px/frame). It updates R#23 once per frame and writes only off-screen ring rows.

The existing CPU-stream benchmark result from run #317 reports, on both `Sony_HB-F1` and `C-BIOS_MSX2_64K`:
- 2 px/frame: 334 frames, zero VBlank deadline misses, zero pixel-byte mismatches.
- 4 px/frame: 167 frames, zero VBlank deadline misses, zero pixel-byte mismatches.

This is openMSX runtime evidence; it does not invalidate the user's WebMSX observation of uneven scrolling. The benchmark's deadline checks and final VRAM readback do not measure subjective frame pacing in WebMSX.

The grouped benchmark runner `tools/run-penguinland-scroll-grouped-bench.sh` and capture script exist, but the current `.github/workflows/openmsx-diagnostics.yml` does not invoke the grouped benchmark. It needs a local run and result review before deciding whether to add it to the CI matrix.

## Actions budget

No GitHub Actions workflow was triggered for this investigation. Existing run #317 artifacts were reused.
