# V9938 native rendering experiments

Standalone original synthetic fixtures. No game ROM, game assets or generated binaries. Use the supplied DevEnv-v1.1 with z88dk-z80asm and openMSX 22.0.

```sh
export DEVENV=/absolute/path/to/DevEnv-v1.1
bash perf-cache02/run.sh
bash perf-cache02/async/run.sh
bash perf-adaptive03/run_all.sh
bash perf-irq04/run.sh
bash perf-irq04/control.sh
```

PERF-02: resource cache/generations, fast VRAM addressing, CPU/VDP overlap.
PERF-03: measured adaptive-policy rejection, explicit producer routing, bounded command FIFO.
PERF-04: IRQ/IM2, VBlank page flip, logical and PSG event cadence. 50 Hz audio spacing remains unresolved.

See each README, summary and validation transcript. These are isolated emulator measurements, not integrated game performance or real-hardware qualification. Generated ROMs, fixture data and full traces are intentionally excluded; scripts regenerate them.
