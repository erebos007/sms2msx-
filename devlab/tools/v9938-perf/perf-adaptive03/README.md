# PERF-03 — Native V9938 policy and command scheduling
2026-12-20 | SMS2MSX generic framework experiments (independent synthetic fixtures).

## Reproduce
Use supplied DevEnv-v1.1, openMSX 22.0 / C-BIOS_MSX2, z88dk-z80asm. No network or CI.
Extract perf-adaptive03 next to DevEnv-v1.1 (or set DEVENV to its absolute path).
`bash perf-adaptive03/run_all.sh`
Each test checks expected states and intentionally faulty variants; all generated assets are synthetic.
Times are emulated CPU/VDP time between operation checkpoints, not host wall time or FPS.

## A. Dynamic cache policy: tested, not selected
PERF-02 measured a break-even near 20% reuse for its fixed 32-byte cells. Here, implement real assembly policy via a RAM JP trampoline updated at 64-render batch boundaries, with probe/cache/direct target. A probe records hits; a direct batch does not maintain tags. Before direct->probe or direct->cache transition all cached identities are invalidated. Mutations, generation wrap, other writers and layout changes retain the PERF-02 contracts.
Variants: probe one batch, hold chosen path for 1,2,3,5,7 batches; alternating hold 2/3; lower threshold 12/64 instead of 16/64; two consecutive low-probe hysteresis variants. The normal cache path does not count hits, so sampling overhead is included only in probe plus the shared trampoline/batch overhead.

First scenario: 73 batches x 64 renders, 5186 total events, including mutation, external writes, wrap and mode transitions. Oracle checks the entire 512-byte region after every event. 13 valid variants pass; direct->probe omitted invalidation fails at event 265 (0-based); direct->cache omitted invalidation fails at 3935. The program asserts command stream ends before 8000h, after an initial longer test exposed execution crossing the unmapped cartridge page.

| Policy | Total ms |
|---|---:|
| fast direct | 1304.625 |
| always cache | 859.074 |
| hold 3 | 871.501 |
| hold 1 | 905.523 |
| hold 2 | 926.424 |
| hold 5 | 927.372 |
| hold 7 | 961.906 |
| alternate hold 2/3 | 868.901 |
| hold 2 lower threshold | 926.424 |
| hysteresis hold 3 | 895.223 |
| hysteresis hold 7 | 1000.493 |
| hysteresis + alternating hold | 867.148 |
| explicit producer mode | 800.716 |

No automatic polling policy beats permanent caching on this sequence. The streaming segments benefit, but the phase-alternation workload exposes sampling alias and mode-change costs. Reject generic auto-switching for now.

## B. Explicit native producer mode
Two entry paths chosen once per batch: fast direct for known exclusive transitory streams, or V3 cache for reusable/unknown. No per-destination metadata updates in bypass; flush tags before returning to cached operation. The fixture labels are producer declarations, not an algorithm that predicts future reuse from the measured oracle.
In first scenario explicit mode reduces total time 6.79% versus permanent cache and 38.63% versus direct. It is not always faster for individual phases.
Independent holdout: seeded workload, 42 batches / 2905 events; some streaming declarations intentionally wrong (unexpectedly reusable resources). All variants pass byte-exact oracle. Correctness is independent of performance labels.
| Workload | always direct ms | always cache ms | auto hold3 ms | explicit ms |
|---|---:|---:|---:|---:|
| first sequence | 1304.625 | 859.074 | 871.501 | 800.716 |
| independent with wrong declarations | 748.504 | 524.249 | 543.231 | 630.175 |
| same independent, conservative declarations | 748.504 | 524.249 | 543.231 | 518.369 |

The wrong declaration costs 20.21% versus cache; defaulting unknown/possibly reusable streams to cache reduces conservative holdout time by 1.12%. This comparison changes the declarations only, keeping the synthetic operations and source bytes identical. Do not select by hindsight using timing data; only use streaming when producer contract justifies it. If unsure, keep the ordinary cache. This is safe optional routing, not a universal performance win.
Instrumented vs no-port-watchpoint timings/state identical for adaptive hold3 and hinted in all profiles. All traces include per-event mode, measured duration and complete VRAM region.

## C. Asynchronous scheduler
Original generic V9938 SCREEN5 HMMV scheduler: four pending FIFO descriptors plus one active command.
- Enqueue preserves strict order, serializes VDP register ownership, and blocks only for FIFO capacity when necessary.
- Nonblocking pump checks CE once; when finished, update completion counter, dequeue and launch next.
- Independent CPU work runs while CE active; at work boundary pump.
- Fence waits for all outstanding work. Both serial reference and blocking queue path select status 2 once per wait, not once per poll. Status 0 restored afterwards.
- CPU read/write VRAM first fences, selects R14 explicitly and includes a shared diagnostic settlement margin. On early test the 16KiB initialization auto-advanced R14: dependent CPU write hit the wrong bank. This was corrected and reverified.
- Modulo-256 submitted/completed counters track logical completion; invariant (submitted - completed) mod 256 = pending + active verified after each operation, including wrap. No external game-visible flags simulated.

475 ops, 4 pending and 5 outstanding reached; actual counter wrap observed. CPU checksum/readback and VRAM byte oracle at every fence/read/write; 16KiB VRAM checked. Timing and state match with/without port watchpoints. Negative variant skips CPU-write fence and fails at op 237.
| workload | serial ms | queued ms | reduction | status polls serial -> queued |
|---|---:|---:|---:|---:|
| independent CPU work | 458.177 | 321.198 | 29.90% | 33564 -> 16829 |
| FIFO saturation, no CPU work | 1453.481 | 1444.560 | 0.61% | 168264 -> 164807 |
| immediate dependencies | 289.247 | 289.708 | -0.16% | 33800 -> 33707 |
| mixed commands and CPU work | 1231.869 | 879.004 | 28.64% | 71527 -> 28181 |

This is a narrower command engine contract than a full renderer (fixed 256-px HMMV width, one VRAM bank for explicit CPU reads/writes; no arbitrary command rectangles, no IRQ overlap). The queue is useful when CPU work is independent; merely buffering or adding dependencies creates no material gain.

## Decision tree
1. Does a producer guarantee transitory writes with negligible reuse and exclusive access to destination slots during its batch? If yes, direct; otherwise default cache. On next cached batch invalidate identities affected by bypass (in this prototype all).
2. Does independent CPU work exist during VDP command? If yes, enqueue/pump and do work, fence at dependency. If no, serial or bounded queue with no expected performance advantage.
3. Before any CPU access to dependent VRAM or command that cannot be reordered, fence. Preserve all externally observable completion semantics. Never treat a submitted command as completed.
4. Any state divergence or unbounded queue wait: reject; first localize missing invalidation/barrier or addressing.
5. Qualification next: IRQ-safe ownership, scheduling/display budgets, real hardware, native renderer integration for original applications.

No existing game code/ROM changed, no game assets included, no GitHub push or CI, no physical MSX2 measurement or frame-rate claim.
