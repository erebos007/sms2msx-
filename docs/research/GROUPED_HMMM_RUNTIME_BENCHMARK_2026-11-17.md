# Grouped HMMM runtime benchmark diagnosis — 2026-11-17

## Scope

Run the existing grouped-HMMM 55-band benchmark locally under the pinned openMSX 22.0 emulator and the normative generic MSX2 reference profile. No GitHub Actions were triggered.

## Reproducible inputs

- ROM Build workflow #316 / run ID `44092327519`.
- ROM Build source commit: `7fe0fcbb91e0b3c1bcc92db0507b5116ce7a5276`.
- Matching openMSX Diagnostics workflow #317 / run ID `44092511774`, same source commit.
- ROM: `penguinland-scroll-grouped-bench-real-assets.rom`.
- ROM SHA-256: `7dd92e22e4e2fc79647644940285f86d3451e3cc5321b37cd326b8cbdf27b1ac`.
- Machine: project-owned `C-BIOS_MSX2_64K` (64 KiB main RAM, V9938, 128 KiB VRAM).
- Emulator: openMSX 22.0.
- Result block: 84 bytes at CPU address E000h.
- Result SHA-256: `78503800d5e7d6a67e0a2fbdcbb3ed49cffdfaaf650c843d09647f5eaa9106b7`.

The ROM hash matches the copy in the user-facing ROM test pack and in ROM Build #316. The run's source commit is pinned above; this is not a new build from the current documentation-only HEAD.

## Capture method

The benchmark was run locally with a Tcl state poll rather than relying on the repository's fixed 130-second capture delay. The poll checked the result marker at E000h and completion byte at E001h, then read the complete 84-byte block. openMSX throttle was disabled for this run. A second earlier attempt with a fixed-delay script had a working-directory error and is not used as evidence.

## Raw result

Header: `A5 E3 05 04`
- A5: result block initialized.
- E3: at least one expected scenario classification did not match.
- 05: five scenarios.
- 04: four-command pump budget.

| Requested speed | Logical steps | HMMM commands | Visible band misses | Min ready slots | Max request wait | VBlank overruns | Min deadline slack | First missing band | Observed pass |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| 1.00 px/frame | 799 | 1,794 | 0 | 15 | 0 | 255 (saturated) | +20 px | — | No |
| 1.50 px/frame | 577 | 1,794 | 0 | 15 | 0 | 255 (saturated) | +15 px | — | No |
| 2.00 px/frame | 465 | 1,794 | 0 | 14 | 0 | 255 (saturated) | +1 px | — | No |
| 2.25 px/frame | 457 | 1,794 | 1 | 14 | 0 | 40 | +3 px | 20 | No |
| 2.50 px/frame | 456 | 1,794 | 1 | 14 | 0 | 23 | +4 px | 18 | No |

All scenarios reported scheduler fault 0 and completed all 1,794 grouped HMMM commands. The overrun counter is an 8-bit saturating counter; 255 means at least 255 observations, not an exact count.

## Interpretation

The result is **not a grouped-HMMM PASS**. The first three scenarios have no visible missing-band observations and positive recorded slack, but all three also saturate the VBlank-overrun counter. The benchmark's observed-pass predicate requires zero visible exposures, zero scheduler faults, zero VBlank overruns, the expected command count and full completion. It therefore correctly reports those scenarios as failed under its current strict timing contract.

The VBlank measurement is meaningful. The V9938 manual defines S#0 bit 7 as the vertical scanning interrupt flag and specifies that reading S#0 resets it. The test clears any pending S#0 flag, waits for the next VBlank flag in `wait_vblank()`, runs the HMMM pump, then reads S#0 again. A set flag at that final read means another VBlank occurred during the pump interval. The manual also defines S#2 bit 0 as CE (command execution), matching the grouped scheduler's `wait_ce()` polling when R#15 selects status register 2.

Primary reference: Yamaha, *V9938 MSX-VIDEO Technical Data Book*, status registers S#0 and S#2; <https://map.grauw.nl/resources/video/yamaha_v9938.pdf>.

Consequently, the test's nominal `speed_px_per_frame` is not necessarily the actual scroll speed per physical VDP frame when a pump crosses VBlank. The code advances R#23 once per logical `frame_step()`, but the HMMM pump may span more than one actual display frame. This explains how a nominal 2 px/frame scenario can show no missing bands while still failing its VBlank timing contract: the scroll consumer is not advancing at the requested rate per actual frame.

The user-observed WebMSX grouped-scroll demo remains a valid visual observation (correct assets and subjectively smooth vertical motion). It does not override this instrumented timing result; the demo and the benchmark do not establish identical frame cadence.

## What is and is not established

Established:
- The ROM executes and returns a structurally valid 84-byte result block.
- All 1,794 grouped HMMM commands complete; no scheduler fault is reported.
- At nominal 1.0, 1.5 and 2.0 settings, no visible band mismatch was recorded during the test's logical scroll progression.
- The current strict four-command/VBlank contract fails: VBlank overruns are nonzero in every scenario and saturate in the first three.

Not established:
- The exact number of VBlank overruns for the first three scenarios (counter saturated).
- The actual effective pixels-per-physical-frame for each scenario from this result block alone.
- Whether the dominant cost is HMMM engine execution, command-register setup, the current polling/synchronization sequence, or a combination.
- A sustainable production scroll speed for the grouped path.

## Next experiments — local first, no Actions

1. Instrument each `frame_step()` with actual VBlank/frame observations and record how many HMMM commands finish between consecutive VBlank edges. Do not infer physical frame rate from the logical step counter.
2. Record the per-pump command count and elapsed VDP-frame count. The current result block does not expose `max_commands_per_frame` or per-command timing.
3. Test smaller pump budgets (e.g. 1, 2, 3) and a lower scroll-speed point (0.5 px/frame), without changing the production scheduler until the cause is isolated.
4. Re-evaluate the benchmark predicate only after the timing semantics are corrected. Do not simply remove the VBlank-overrun check to turn the result green.
5. Once the local harness and thresholds are sound, integrate the state-based capture and grouped benchmark into one meaningful test-harness update. Only then consider one grouped CI run on both reference profiles.

No production code was changed and no GitHub Actions minutes were consumed in this investigation.


## Independent R#23 / physical-frame trace

A second local run used `tests/vdp/trace_grouped_r23.tcl` against the same ROM hash. The Tcl `after frame` callback counted actual openMSX display frames and sampled VDP R#23 while R#1 display-enable was active. The result block captured by this trace is byte-identical to the first run (SHA-256 `78503800d5e7d6a67e0a2fbdcbb3ed49cffdfaaf650c843d09647f5eaa9106b7`).

| Nominal scenario | Active VDP-frame interval | Scroll distance | Effective average |
|---:|---:|---:|---:|
| 1.00 px/logical step | 554 → 1535 (981 frames) | 668 px | 0.681 px/VDP frame |
| 1.50 px/logical step | 1795 → 2554 (759 frames) | 668 px | 0.880 px/VDP frame |
| 2.00 px/logical step | 2814 → 3465 (651 frames) | 668 px | 1.026 px/VDP frame |
| 2.25 px/logical step | 3725 → 3814 (89 frames) | 108 px before first exposure | 1.213 px/VDP frame |
| 2.50 px/logical step | 4624 → 4678 (54 frames) | 75 px before first exposure | 1.389 px/VDP frame |

The first three scenarios complete the full 668-pixel traversal. The last two are partial because the benchmark blanks the display after the first visible-band exposure. The R#23 trace independently confirms that nominal logical scroll speed is not physical VDP-frame speed when the HMMM pump overruns. In particular, the nominal 2.0 case advances at about 1.03 px per actual VDP frame, which explains its zero visible band misses despite failing the strict VBlank-overrun contract.

This is strong evidence that the current grouped path is operating near the older ~1 px/VDP-frame throughput envelope in this benchmark, not at the nominal 2 px/VDP-frame rate. This is a benchmark/runtime measurement on the supplied ROM and generic openMSX profile, not a physical MSX measurement or a claim about every gameplay implementation.
