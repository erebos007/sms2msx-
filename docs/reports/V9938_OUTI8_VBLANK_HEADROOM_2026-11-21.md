# SMS2MSX — OUTI×8 versus OTIR: CPU headroom under synthetic VBlank load

**2026-11-21. Status: locally validated in openMSX 22.0; source publication to main.**
Repository authority: `erebos007/sms2msx-`, base `main` commit `2bc837f56339e70d636963e46d43190d050fe6fe`. The development workspace derives from the user's offline ZIP, has no `.git`, and differs from current `main`. Only the individually reconciled files in this commit are published; never replace remote `main` wholesale.

## Engineering question

Would a fixed 8-byte unrolled `OUTI` transfer increase available VBlank CPU headroom relative to `OTIR`, even when sprites and a scrolling 32x32 PNT ring are being serviced? Audio, collision and actual Cameel/egg gameplay do not yet execute; the previous 691/691 VBlank checks have **no reserved CPU budget** for those components.

### Test setup and controlled variables

- Emulator: pinned openMSX 22.0, `C-BIOS_MSX2_64K`, V9938 128 KiB VRAM.
- Compiler: z88dk 2.5; independent 128-KiB ASCII8 and ASCII16 MegaROM builds, from identical source/assets with `SMS2MSX_BENCH_OUTI8` as the *only transfer policy* switch.
- Level 1 authentic tilemap and G3 packed graphics from tracked project assets; actor movements and colors are **synthetic**, not reverse-engineered Penguin Land behavior.
- 691 frame scheduler; 688 one-pixel camera increments, 86 PNT row replacements in 344 eight-byte transfers, three synthetic mobile actors, nine forbidden D8h Y exclusions; SAT and changed sprite colors uploaded during VBlank.
- Active display and sprite load are enabled; S#2.VR checked after PNT, SAT and color uploads, then R#15=0 restored.
- Benchmark-only `LD B,N` / `NOP` / `DJNZ` loop **after uploads and before S#2.VR sampling**, with interrupts still disabled. For N>0, nominal cost **17N+2 T-states**. N=128 adds 2178 T; N=152 adds 2586 T. This loop is NOT an audio ISR or gameplay workload.
- Independent openMSX VRAM debugger checks **per run**: 1,024 PNT bytes, 4×720 G3 pattern bytes, 4×720 G3 color bytes, 128 SAT bytes, and 48 Sprite Mode 2 color bytes. Z80 result signatures also checked.
- ASCII8 N=0/128/152 reproduced in two independent executions each; ASCII16 N=0 duplicated, N=128/152 one execution per strategy. Additional exploratory ASCII8 N=112/144/160/192/208/224/240/255 runs were performed.

## Quantitative result

**Negative S#2.VR samples out of 691** (NOT physical dropped frames):

| Added synthetic work | ASCII8 OTIR | ASCII8 OUTI×8 | ASCII16 OTIR | ASCII16 OUTI×8 |
|---|---:|---:|---:|---:|
| 0 T | 0 | 0 | 0 | 0 |
| 2,178 T | 1 | **0** | 2 | **0** |
| 2,586 T | 7 | **3** | 6 | **4** |

- Probe: `tests/vdp/screen4_g3_banked_sat_budget_probe.c`; runner `tools/run-screen4-g3-sat-budget-sweep.sh`.
- Example: `SMS2MSX_BUDGET_PADS='0 128 152' SMS2MSX_BUDGET_MAPPERS='ASCII8 ASCII16' SMS2MSX_BUDGET_REPEAT=1 sh tools/run-screen4-g3-sat-budget-sweep.sh`.
- Original ROM hashes, captures, results and `build/sat-budget/measurements.csv` are preserved in the local handoff archive `SMS2MSX_OUTI8_HEADROOM_FRAMEWORK_2026-11-21.zip`, SHA-256 `cd7a93ba503ea84b2aecf607e14779b331ccfdd4f12b01698359521b015699da` (binary build artifacts deliberately not committed).
- Z80 instruction theory: 8×`OUTI` = 128 T, `OTIR` B=8 = 7×21+16=163 T. Difference **35 T per 8-byte body**, excluding calls, pointer/address setup and code placement.
- Near-boundary differences are consistent with higher throughput, but **not an isolated measurement of 35 T**; generated code layout and C dispatch overhead can differ. No instruction-level trace or real-hardware timing proof was captured.
- Exploratory N=255 (~4,337 T) exhausted the tested budget: both strategies had 15 negative samples in ASCII8.

## Framework interface and decision

New `src/backend/msx2/vdp_transfer_policy.h` selects a strategy **at compile time**, per game/backend, with **no per-transfer runtime dispatch branch**:

- `SMS2MSX_VDP_TRANSFER8_STRATEGY=0` (default): prepared `OTIR`; conservative.
- `SMS2MSX_VDP_TRANSFER8_STRATEGY=1`: prepared 8×`OUTI`; **opt-in** while physical V9938 pacing is unverified.
- `sms2msx_vdp_upload_fixed8_prepared(addr,ram_ptr)` is the call site for eight-byte RAM-to-VRAM chunks. Longer transactions retain the existing generic prepared transfer.
- Both require caller-held `DI`, stable ordinary RAM, and exclusive VDP-port ownership. The `atomic()` wrapper unconditionally executes `EI` and therefore must not be invoked with interrupts already disabled.
- `tests/test_msx2_vdp_transfer_policy.py` validates default, opt-in and invalid settings.

**Decision:** retain OTIR as default and OUTI×8 as a framework opt-in. Calibrate per-game CPU reserves as audio, enemies, input and collisions are added, and test physical V9938 port timing before asserting general hardware safety.

## Limitations and next work

1. S#2.VR is a coarse end-of-work-in-VBlank check, not a cycle-accurate deadline.
2. Synthetic work with interrupts disabled is not a substitute for real audio ISR, game logic and interrupt contention.
3. The remote `main` 720-frame MegaROM with mutable world/dirty queue/32-line recovery is **distinct** from this 691-frame static-world SAT fixture. Preserve and merge its scheduler; do not regress it.
4. Local checks from source archive: `sh devlab/validate-local.sh` **43 PASS**, `sh tools/validate-toolchain.sh` PASS, `sh devlab/doctor.sh` PASS with SDL3/sndio runtime-deb paths. No GitHub Actions.
5. Next: integrate SAT/VDP transfer choice with the 720-frame mutable scheduler on ASCII8 and ASCII16; verify PNT, recovery, G3 VRAM, SAT and colors; then proceed to authentic Penguin Land gameplay.

**CI policy:** GitHub Actions remain **manual-only**. Publishing ordinary commits to main is allowed and expected.
