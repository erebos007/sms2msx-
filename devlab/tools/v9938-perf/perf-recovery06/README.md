# PERF-06 — Recoverable native V9938 audio clock

Independent synthetic fixture, no game code, assets or music. Builds with DevEnv-v1.1 z88dk-z80asm; runs on openMSX 22.0, C-BIOS_MSX2_EU.

## Policy selected

The line IRQ clock uses PERF-05's guarded 313 events per 262 PAL VBlanks. Derive a separate quota of 1 or 2 events for each interval between VBlanks. Compare serviced event count with quota at VBlank; also reject a pending line flag at that boundary, since the schedule deliberately guards VBlank. On fault, reset the schedule epoch, not the monotonic audio event count. Never synthesize missed ticks. If S1 bit 0 is set on fault, disable line IRQ temporarily and anchor at the next VBlank; otherwise rearm immediately. This is the DEFER_PENDING configuration.

## Validation

Run `DEVENV=/absolute/path/to/DevEnv-v1.1 bash run.sh`.
Twelve ROM configurations; each observes 530 VBlanks and verifies 302 completed asynchronous HMMV fills, R19/R23 relation, R15 restoration, independent quotas, monotonic ticks and six synthetic PSG register values. A control counts 3792 writes each to ports A0 and A1 during 632 audio events. All local emulator tests pass.

| Scenario, selected policy | Faults / injections | Deferred | Longest tick interval |
|---|---:|---:|---:|
| Normal | 0 / 0 | 0 | 17.326 ms |
| Discard one line event | 1 / 1 | 0 | 23.638 ms |
| Disable line source twice | 2 / 2 | 0 | 39.873 ms |
| Long DI (about 46 ms) | 1 / 1 | 1 | 73.250 ms |

Always immediate rearm detects a second failure after long DI; always deferred adds about 20 ms after the shorter faults. The conditional policy avoids both here. Minimum measured separation exceeds 16.23 ms in all configurations. Within each valid schedule epoch, deviation from intended line spacing is at most 0.007 ms across the tested configurations (distinct from the nominal-period jitter due to schedule quantization).

## Limits

This is a fault detector and bounded resynchronization in these tested cases, not recovery of exact elapsed time. Multiple coalesced VBlanks cannot be reconstructed; lost samples remain lost, and restarting the epoch may change the phase. Actual sound output, physical hardware, arbitrary interrupt masking phase, other video modes and driver integration have not been qualified. Next: sweep mask phase/duration, then evaluate overhead and select a production-facing interface without assuming the emulator result generalizes.
