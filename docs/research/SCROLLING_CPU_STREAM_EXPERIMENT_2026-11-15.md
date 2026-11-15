# Penguin Land — CPU scanline streaming experiment — 2026-11-15

## Session handoff — 2026-11-15 — VDP timing / active-display CPU streaming

### Normative hardware model (user correction)

Treat the target as **MSX2 standard hardware**, not as per-machine VDP/timing profiles:
- The Z80 CPU architecture and instruction timings are common to MSX2 machines; do not create separate scrolling timing models per manufacturer.
- MSX2 machines using the V9938 with 128 KiB VRAM share the VDP register set and VDP timing behavior. The scrolling/transfer benchmark is therefore one common V9938 benchmark.
- Differences such as primary/secondary slots, page-3 RAM mapping, BIOS hooks, RAM size and OEM firmware belong to the machine-adaptation/slot layer. Keep OEM-specific probes only for these differences.
- Normative target remains MSX2, 64 KiB main RAM, V9938, 128 KiB VRAM. HB-F1 is a secondary slot/BIOS compatibility check, not a distinct performance target. NMS 8250 remains deferred.
- User reference: https://www.msx.org/wiki/Category:MSX2_Computers (MSX Wiki model table distinguishes RAM, chipset, VDP, expansion and firmware; many distinct models list V9938).

### Important benchmark correction: 212-line SCREEN 5

Commit `20d10d3c329bf4ee5c2725cd0cb80111971ba299` is current HEAD at handoff. It contains:
- SCREEN 5 R#9.LN=1 (212-line mode) in `src/backend/msx2/vdp.c`, preserving the BIOS native NT bit from mirror `FFE8h`.
- A CPU scanline streaming experiment in `tests/vdp/penguinland_scroll_cpu_stream_bench.c`.
- The stream synthesizes 128 packed bytes per scanline and sends them via Z80 `OTIR` to VDP data port `98h`, writing only rows outside the 212-line viewport in the 256-line ring. Streaming is triggered after the 44-pixel initial lead is consumed. R#23 is updated at the frame boundary; the off-screen row transfer is attempted during active display.
- Frame synchronization was changed from S#0.F polling to S#2.VR level transitions because the F flag polling path proved unreliable in the diagnostic. The benchmark explicitly waits for active display and checks whether S#2.VR rises again before the upload completes.

### Latest diagnostic result — run #108 (43670381575), 2026-11-15

The run completed with failure on both generic C-BIOS_MSX2_64K and Sony_HB-F1. The failure is in the **new CPU-stream benchmark's top-level completion marker**, not in the preceding standard scroll benchmark:
- Standard HMMM scheduler benchmark completed on both profiles and reproduced its prior result: 0.5 and 1 px/frame sustainable; 1.25/1.5/2 px/frame unsustainable. Generic and Sony traces are equivalent, as expected for common V9938 timing.
- CPU-stream result block captured identically on both profiles:
  `A5 E3 02 80 02 01 00 01 4E 01 00 00 FF FF FF FF 04 01 00 01 A7 00 00 00 FF FF FF FF`
- Decoded per-scenario records appear internally successful:
  - 2 px/frame: pass=1, deadline misses=0, deadline_clear=1, frames=0x014E=334, pixel mismatches=0.
  - 4 px/frame stress case: pass=1, deadline misses=0, deadline_clear=1, frames=0x00A7=167, pixel mismatches=0.
- But result header byte 1 is `E3` (failure) instead of `5A`, so the runner correctly fails. This is an unresolved inconsistency between the per-scenario records and `target_pass` calculation in `runtime_main()`. Do **not** claim this experiment as PASS until the marker logic is fixed and the entire CI run passes.
- ROM SHA-256: `c38fabdc5d78d1bbe64fcca4ef511ba043a644e581729a0b9fb5fe5d9320c9f5`.
- Generic artifact ID `14143714236`; Sony artifact ID `14143304956`.

### Next actions — in order

1. Fix the CPU-stream result marker. Inspect why `target_pass` in `runtime_main()` evaluates false despite the first scenario record containing `02 01 00 01 4E 01 00 00`. Prefer explicit local reads of the scenario record and/or simplify the marker logic; keep the Python runner's independent checks of the 2 px/frame record (334 frames, zero deadline misses, zero pixel mismatches).
2. Rebuild and rerun both profiles. Expected per-record 2 px/frame result is the current captured one; 4 px/frame remains a stress case, not a target requirement. Verify complete result block and artifacts.
3. Once validated, update the benchmark report and project status. Keep the standard scheduler/HMMM benchmark separate from CPU streaming; don't conflate their budgets or measurements.
4. Revisit whether the CPU stream is a viable production path: it currently sends 128 bytes/scanline with OTIR and depends on V9938 allowing writes to off-screen VRAM during active display. Check data sheet timing and openMSX implementation; physical V9938 validation is still needed.
5. Only after the streaming method is genuinely validated, compare the original Penguin Land SMS scrolling cadence against 2 px/frame (or determine actual cadence from original ROM/disassembly). Original SMS ROM binary is still not confirmed present in Library; checkpoint v10 only had extracted assets.
6. Keep one common V9938/Z80 timing model. Add machine-specific tests only for slot/page mapping, BIOS services and RAM discovery. Do not create a separate Sony timing profile.

### Important caution

The earlier 1 px/frame ceiling applies to the **four-HMMM-per-frame scheduler path** (64 HMMM commands per 16-pixel band). It is not a fundamental V9938 limit and must not be carried over as the limit of the CPU-stream experiment. The CPU-stream path has a different transfer mechanism and its captured records suggest it may sustain 2 px/frame, but the marker inconsistency means this is not yet accepted evidence.

### Source state

- Current HEAD: `20d10d3c329bf4ee5c2725cd0cb80111971ba299` — “Use VDP S#2.VR level for frame synchronization”.
- The 212-line + active-display CPU stream implementation is in this commit and its ancestors.
- Latest diagnostics run #108: `43670381575`, conclusion FAILURE only because CPU-stream marker check failed on both profiles.


## Marker instrumentation — next diagnostic build

The CPU-stream result block now reserves 12 bytes after the two 12-byte scenario records (total capture: 40 bytes). The target-marker decision snapshots the seven bytes used by the 2 px/frame predicate, evaluates each condition independently, and stores:
- diagnostic bytes 0–6: raw predicate inputs in evaluation order;
- byte 7: predicate bitmask (bits 0–6 correspond to pass, zero overruns, deadline clear, frame low, frame high, error low, error high);
- byte 8: computed target-pass boolean;
- byte 9: header marker before final assignment;
- byte 10: stress scenario speed;
- byte 11: stress scenario pass flag.

Expected diagnostic block for the previously captured scenario records:
`01 00 01 4E 01 00 00 7F 01 00 04 01`.

This is diagnostic instrumentation only: the scroll loop, OTIR transfer, VDP timing checks, scenario records, and Python acceptance criteria remain unchanged. The next CI run must establish whether the mismatch is in the predicate inputs, predicate evaluation, or result-memory observation.
