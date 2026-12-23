# PERF-07 — IRQ latency envelope and cooperative work

Standalone original synthetic fixture, derived from PERF-06. No game code,
assets or audio content. C-BIOS_MSX2_EU, openMSX 22.0, z88dk-z80asm.

## Reproduce

```sh
export DEVENV=/absolute/path/to/DevEnv-v1.1
bash run.sh
python3 validate.py
```

90 configurations: two controls, 42 combinations each for raw and chunked DI,
four sustained interruptible CPU workloads. The phase is a pre-mask loop
count (0, 300, 700, 1100, 1500, 2000), not a precise raster timestamp.
Mask durations use 30, 120, 400, 900, 1800, 3000, 5500 iterations.
Trace logs give actual emulated phase and duration. Raw durations range
approximately 0.26–46.1 ms. The chunked version processes the same number
of synthetic work iterations, not an identical number of CPU cycles.
It executes at most 24 iterations between EI windows (EI followed by NOP).
Do not split an indivisible VDP port transaction; this applies only to
CPU work or operations whose state is consistent at chunk boundaries.

## Findings

| Metric | Raw DI | Chunked DI (24 iterations) |
|---|---:|---:|
| Test cases | 42 | 42 |
| Quota detects at least one fault | 16 | 0 |
| Undetected gap below 15 ms | 5 | 0 |
| Minimum tick gap | 8.454 ms | 15.997 ms |
| Maximum tick gap | 76.498 ms | 17.327 ms |
| Max error vs intended interval within epoch | 8.235 ms | 0.293 ms |

Every chunked case delivered all 107 expected ticks in 90 observed VBlanks
with zero quota faults and verified PSG values and VRAM. All accepted command
completions (minimum 49 in chunked cases) verified against the expected
bytes and CE=0. The raw failures are deliberate negative tests, not passing
audio-cadence tests. A quota monitors counts, not service latency, so it
cannot detect every delayed event.

The normal vs unchecked control measures 108.394 microseconds additional
median VBlank ISR duration (about 0.54% of a 19.937 ms PAL frame).
The probes measure the code between entry and exit, not the complete
hardware interrupt acknowledge + return. Both controls produce 107 ticks.
No extrapolation to a real game loop is implied.

Sustained interruptible workload (iteration count per main loop):
900/1800/3000/5500 => 51/51/68/38 completed HMMV fills; no audio faults.
5500 overshoots the 90-frame stop threshold by 2 VBlanks because main
checks it only when it regains control. Rate using observed frames:
28.42/28.42/37.90/20.72 fills/s. The non-monotonic rate reflects polling
and command completion timing, not a general performance gain.

## Decision

Keep conditional rearm as fault containment, not as the primary timing
guarantee. Prefer interruptible CPU work and tightly bounded atomic
port operations. The 24-iteration limit is qualified only for this exact
synthetic loop and tested phases; it is not a universal critical-section
budget. The 15 ms minimum is an engineering gate for this fixture, not a
perceptual audio standard. Hardware, actual application integration,
arbitrary phases, scheduler/command queue performance and actual audio
waveform remain unqualified. Next test: continuous command producer
with interruptible CPU work, measure occupancy and completion latency.
