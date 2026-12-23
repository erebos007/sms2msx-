# PERF-02 — Native V9938: qualification of resource caching and CPU/VDP overlap
2026-12-20 — SMS2MSX framework, independent synthetic artifacts only.

## Run locally
Requires supplied DevEnv-v1.1 (z88dk-z80asm, openMSX 22.0, C-BIOS_MSX2).
Extract perf-cache02 next to DevEnv-v1.1, or export DEVENV=/absolute/path/to/DevEnv-v1.1.
Run `./perf-cache02/run.sh` then `./perf-cache02/async/run.sh`.
No git, network or CI. These ROMs are independent fixtures, not a game or game assets.

## 1. Cache with resource generations
32-byte aligned sources, 8 identities, 16 fixed VRAM destinations, 512 bytes total at 4000h.
V1 uses separate ID and generation tables. V2 stores a pair per destination (32 bytes).
V3 combines V2 with fast address calculation via rotations, with a matching direct fast baseline.
All variants use synchronous transfers and serialize access (DI). Register 14 selects the fixed 16 KiB VRAM address bank.
The identity is (source ID, generation, destination). Write the identity only AFTER completion of the upload.
A source mutation increments its 8-bit generation. Before wrap can alias an old generation, invalidate all.
A direct writer invalidates the corresponding destination. A layout/mode/reset invalidates all.
Generic preconditions: caller validates IDs/ranges, excludes concurrent writers, and calls the required invalidation hooks.
The fixture is a prototype, not a drop-in module for arbitrary RAM layouts, interrupt policies, VRAM banks, or transfer lengths.
Cache metadata for V2/V3: 32 bytes + 8 generation bytes, plus resource storage; IDs FF denote invalid.

### Oracle & timing
A Python reference model independently applies each event and predicts all 512 bytes in the region.
3135 operations per variant; exact comparison after each operation (not merely end-of-frame hashes).
Baseline, V1, V2, fast baseline and V3 pass. Two broken builds must fail:
- omission of wrap invalidation: first mismatch at operation 1348 (zero-based);
- omission of external-writer invalidation: first mismatch at operation 1382.
Additionally, the initial V2 development run found an address alias at slot 8 (OR 10h instead of ADD 10h); corrected and all tests re-run.
With/without port watchpoints: V3 and fast baseline match states and individual emulated durations exactly (max absolute delta 0).
Timings measure before dispatch to after operation, using openMSX emulated clock. Not real frame rate.

### Measured time savings, V3 vs fast direct
Positive = less time.
| Pattern | Reuse | Direct data writes | V3 data writes | Time saved |
|---|---:|---:|---:|---:|
| Stable | 192/192 | 6144 | 0 | 81.15% |
| Cold | 0/192 | 6144 | 6144 | -19.30% |
| Mixed | 288/384 | 12288 | 3072 | 55.90% |
| Source mutations | 224/272 | 8704 | 1536 | 62.07% |
| External writes | 64/144 | 6656 | 4608 | 16.95% |
| Random low-locality | 37/406 | 13696 | 12512 | -10.10% |
| Controlled 10% reuse | 20/200 | 6400 | 5760 | -9.12% |
| Controlled 15% reuse | 30/200 | 6400 | 5440 | -4.11% |
| Controlled 20% reuse | 40/200 | 6400 | 5120 | 0.91% |
| Controlled 25% reuse | 50/200 | 6400 | 4800 | 5.92% |
| Controlled 50% reuse | 100/200 | 6400 | 3200 | 31.00% |

Fast direct address calculation reduces the time of 192 direct renders from 58.144 to 52.083 ms (-10.42%).
Break-even is between 15% and 20% for this exact fixture; use ~25% conservative threshold in subsequent experiments, not as a guaranteed universal constant.
For low-locality streaming, prefer an unconditional fast upload; invalidate the relevant destination identities before cached use, including writes by any other producer.
Adaptive runtime policy and integration not yet implemented. Invalidate once at an exclusive streaming batch boundary if all destinations are known; never leave stale cache metadata. Benchmark policy overhead before selecting it.

## 2. CPU / VDP overlap
Independent SCREEN5 HMMV fill test with 256px width, 8 or 64 lines, independent Z80 work.
Serial = launch, wait CE, compute. Overlap = launch, compute, wait CE.
CPU work modifies only a RAM checksum. VDP output and checksum are compared after each complete operation (56 per variant, 16 KiB VRAM). No CPU VDP access during independent work. Compare both variants with and without port watchpoints (identical times and data). Negative control omits the final barrier and fails immediately, at op 0.
| Lines | CPU work iterations | Serial ms | Overlap ms | Time saved | CE polls serial -> overlap |
|---:|---:|---:|---:|---:|---:|
| 8 | 0 | 25.200 | 25.033 | 0.67% | 2873 -> 2853 |
| 8 | 40 | 30.321 | 24.069 | 20.62% | 2812 -> 2066 |
| 8 | 400 | 81.059 | 57.509 | 29.05% | 2818 -> 8 |
| 64 | 0 | 189.325 | 189.123 | 0.11% | 22456 -> 22432 |
| 64 | 40 | 196.767 | 190.154 | 3.36% | 22672 -> 21883 |
| 64 | 400 | 246.567 | 189.182 | 23.27% | 22566 -> 15719 |
| 64 | 1600 | 414.898 | 226.469 | 45.42% | 22491 -> 8 |

Each row totals 8 operations. Time includes command launch, CPU work and barrier. Small changes in no-work case reflect raster/VDP scheduling differences; no material gain asserted.
The method is to overlap dependency-free CPU work, not to drop CE synchronization. Waiting must occur before dependent VRAM reads, writes or command submission. Keep VDP register/status ownership consistent if interrupts are enabled.
These are empirical results on openMSX C-BIOS_MSX2, not real-machine tests.

## Decision tree for native framework
1. Resource output depends on known exact identity, source generation and destination?
   - no: direct fast upload, explicit invalidation.
   - yes: measure hit rate and CPU cost. Below ~20% reuse on comparable workload, prefer fast direct.
2. If cache worthwhile: test all producers, wrap, mode/layout changes, external writes; only adopt after oracle passes and measured total time falls.
3. Is a VDP command active, with independent CPU work available?
   - yes: run independent work, defer barrier to first dependency.
   - no: retain wait. Don't poll as an end in itself.
4. Any output discrepancy, timing contract change, or unsupported access collision? Reject that variant and isolate first divergence.
5. For integration into an original native renderer, measure logic tick time, active CPU, CE polls, VRAM bytes and visible presentation separately; repeat on physical V9938.

## Limits
No modification of a commercial game ROM or recreation of its code/assets; all code and data here are newly constructed generic fixtures. No claim about frame-rate gains in a specific game. No test on physical hardware, no interleaved IRQ validation, no adaptive policy implementation, no integrated renderer release, no CI or GitHub push. Sources and reports from PERF-RE01 remain unchanged.
