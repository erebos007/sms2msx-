# PERF-05 — Audio clock native V9938: 50 Hz display / NTSC event cadence
2026-12-20 | Standalone original synthetic PSG events, z88dk-z80asm / openMSX 22.0.

## Reproduce
Set DEVENV=/absolute/path/to/DevEnv-v1.1 (or extract next to the supplied DevEnv).
```sh
bash sweep.sh
bash run.sh
bash control.sh
```
No game ROM, game assets, emulator download, network or CI. The fixture uses IM2 and both VBlank and line IRQ. R15 restored to S0 before EI. Each audio event writes PSG register 8; it is a timing probe, not music or a sound engine.

## Technical references and measured assumptions
- Yamaha V9938 application manual, R19/R23 and status flags S0/S1: https://map.grauw.nl/resources/video/v9938/v9938.pdf
- openMSX implementation (current upstream; measured installed build is 22.0): https://github.com/openMSX/openMSX/blob/master/src/video/VDP.cc
- Sweep: 10 R19 values (0,52,104,156,192,208,212,240,250,255) on each C-BIOS_MSX2 60 and C-BIOS_MSX2_EU 50, 16 VBlanks each.
- Results: all tested values fire on PAL, including 255. NTSC 250/255 do not fire on this configuration. Measured line period ~63.697 µs; PAL frame ~19.937 ms, NTSC ~16.688 ms. Assumes fixed SCREEN5 212-line configuration, R18 default; not a claim for every VDP mode or machine.

## Scheduling
PERF-04's 50 Hz VBlank accumulator produces occasional back-to-back PSG writes ~62 µs apart. The target here is the **measured MSX NTSC** timing (262 scanlines/event), not an independently measured SMS music clock.

PAL nominal approximation 6 events / 5 frames -> ~60.191 Hz, ~0.447% fast relative to 59.923 Hz reference. Exact ratio is 313 events / 262 PAL frames, since PAL frame is 313 scanlines and target event period 262 scanlines. Generate a cyclic ROM table of 313 physical line targets. No division at IRQ time; advance the pointer and program R19.

Nearest schedule clamps inaccessible PAL lines 256..312. Optimized schedule uses dynamic programming minimizing the maximum inter-event interval error, then total squared interval error and absolute phase error, with phase error constrained to ±32 lines. Guarded schedule excludes line targets 207..218 around the VBlank at line 212, leaving margin for simultaneous R23/R19 reprogramming. Tables close exactly at a 262-frame cycle; maximum absolute phase error relative to ideal is 29 scanlines (~1.85 ms) even though max interval jitter is much smaller.

## Results (measured, 530 VBlanks per configuration)
| Variant | Completed PSG events | HMMV verified | Min interval ms | Max interval ms | Max interval deviation from 262 lines ms | Full-cycle Hz |
|---|---:|---:|---:|---:|---:|---:|
| NTSC fixed line | 529 | 0 | 16.6873 | 16.6887 | 0.0014 | 59.922742 |
| PAL nominal 6/5 | 635 | 0 | 16.2412 | 17.0069 | 0.4475 | 60.190768 |
| PAL nearest exact ratio | 632 | 0 | 14.8416 | 18.5348 | 1.8471 | 59.922744 |
| PAL optimized exact ratio | 632 | 0 | 16.2412 | 17.2804 | 0.5918 | 59.922743 |
| PAL optimized + CPU/HMMV | 632 | 302 | 16.2403 | 17.3086 | 0.6205 | 59.922743 |
| PAL guarded + CPU/HMMV + R23 scroll | 632 | 302 | 16.2403 | 17.3276 | 0.6395 | 59.922743 |
| NTSC + CPU/HMMV | 529 | 302 | 16.6848 | 16.6887 | 0.0034 | 59.922764 |

Finite trace rate and full-cycle rate are reported separately in summary.json. Counts depend on first event phase and end marker; exact sequence/interval oracle checks every pair, including two full PAL cycles. The table guarantees mean rate in scanline units, not an absolute oscillator frequency independent of hardware.

## Stress and negative tests
Stress foreground: fixed 1000-iteration Z80 work, asynchronous HMMV 256px x 8 or 64 lines in page 1, protected R17 and CE sequences. Oracle compares each completed rectangular region byte-for-byte, verifies CE=0 and submitted/completed counters; PSG register 8 checked after every event.
R23 scrolling variant increments offset by 7 at every VBlank, including modulo wrap. R19 calculated from physical target + offset modulo 256. Guarded variant tests actual register equality and deadlines. Unprotected schedule (without the VBlank exclusion) stalls after 20 events on this emulator; next target near line 213 is missed after simultaneous R23/R19 update. Removing R19 correction produces interval errors up to ~306 lines. Deliberately masking IRQ for a long CPU loop produces ~683 line error. All three are expected failures, not passes of a production renderer.
Independent control adds PSG port watchpoints: exactly 632 selector/data pairs, event timestamps and states identical to non-watchpoint trace.

## Decision and limits
Use the guarded exact-ratio table as candidate for PAL 212-line mode when R23 is changed at VBlank; fixed line or VBlank is enough for NTSC when cadence compatible. Restrict changes to R23/R19 ownership to synchronized paths. Keep critical sections bounded; add explicit missed-event watchdog/recovery before integration. No promise of zero jitter; audio timing is improved but physical oscillator, actual audio driver workload, actual audio playback and SMS reference cadence still need qualification. Other heights, R18 changes, other interrupt sources, banking and physical hardware untested. No game code modified.
