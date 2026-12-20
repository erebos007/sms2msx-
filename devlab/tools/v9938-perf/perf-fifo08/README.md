# PERF-08 — Continuous V9938 FIFO pump with native IRQs

Original synthetic SCREEN5 fixture only. No game code, assets or music.
Uses PERF-07 native IM2 guarded line IRQ and VBlank quota. All VDP
transactions use short DI sections; the ISR never manipulates the FIFO.
The queue stores immutable command IDs and expands them to deterministic
HMMV descriptors (256 pixels wide, 8/64 lines, fixed destination in page 1).
Each descriptor is verified at completion before the next overwrites it.

## Reproduce

```sh
export DEVENV=/absolute/path/to/DevEnv-v1.1
bash run.sh
python3 validate.py
```

60 variants: 5 pump policies × 2 FIFO capacities (4/8) × 3 producer bursts
(1/4/8 descriptors per observed VBlank) × 2 CPU work sizes (64/1024 iterations).
Each processes exactly 84 commands in strict order. The producer's target
grows at VBlank; stalled production catches up without discarding commands.
Queue capacity is pending descriptors, exclusive of the one active command.
A producer's independent work runs after enqueue; completion is recorded
only after CE=0. Compare identical logical descriptor/work sequences,
not identical CPU instruction counts. Sliced loop incurs extra tests.

- frame: pump once per observed VBlank.
- eager: pump between producers; poll continuously with queued work.
- sliced: additionally pump at 64-work-iteration boundaries.
- paced64/256: sliced plus 64/256 independent synthetic CPU iterations
  between polls when no more descriptors can currently be produced,
  but queued work remains. HALT if no queued work is waiting.

## Results (openMSX 22.0, C-BIOS_MSX2_EU)

All 5040 command completions verify byte-exact VRAM and CE=0; all queues
drain without loss, reordering or overfill. Independent audio quotas,
monotonic sequence, six PSG registers, R15 restore and R19/R23 relation
verified. Worst clock schedule interval error across all modes: 0.095 ms.

| Policy | Median elapsed (ms) | Median poll count |
|---|---:|---:|
| frame | 2950.356 | 147 |
| eager | 1690.584 | 5588 |
| sliced | 1554.794 | 3078 |
| paced64 | 1556.159 | 1555.5 |
| paced256 | 1607.589 | 1045 |

Matched cases: paced64 reduces elapsed time by 43.26–47.98% versus
frame pump, median 46.71%. Compared with sliced, paced64 reduces
median paired poll counts by 56.35% with at most 1.74% longer elapsed time
(tiny negative difference within timing noise). paced256 reduces median
poll count by 64.30% at up to 6.12% longer elapsed time.

Representative case: 4 pending slots, burst 4, producer work 64.
frame 2950 ms/147 polls; sliced 1515 ms/9625 polls;
paced64 1535 ms/2070 polls, 127104 background iterations;
paced256 1608 ms/711 polls, 160512 background iterations.
The background work is a proxy for interruptible useful work, not an
actual renderer workload or measured CPU utilization.

Increasing capacity 4→8 produces no material throughput improvement in
paced64 (0 to 0.42% slower) and can increase p95 queue delay from 74.14 to
147.16 ms across its cases. Avoid enlarging a FIFO to mask sustained overload.
Queue delay is enqueue→submission; service time is submit→observed
completion, not the physical CE transition. The logged relaunch gap is
observed completion→next submit, not exact VDP idle duration.

## Selected policy

Prefer 4 pending slots and paced64 polling for this fixture. Use producer
backpressure, retain dependency fences from PERF-03, and preserve
interruptible CPU work. Capacity and pacing must be qualified for real
command sizes, deadlines, dependencies and CPU budgets. A fixed 84-command
batch is not a displayed frame or an FPS measurement. No physical MSX2,
actual game driver, arbitrary rectangle/dependency handling or actual audio
waveform tested. Next: deadline-aware backpressure and frame commit/fence
contract on a synthetic renderer.
