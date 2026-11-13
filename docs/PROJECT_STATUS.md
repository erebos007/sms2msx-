# Project Status

Last updated: 2026-11-13

## Reference environment

- Target: MSX2 with Yamaha V9938 and 128 KiB VRAM.
- Reference machine profile: Sony HB-F1.
- Historical development toolchain: z88dk 2.5 and openMSX 21.0.
- The current runtime must be checked before relying on historical installation paths or claiming tests have been rerun.

## V9938 backend

Source files:
- `src/backend/msx2/vdp.h`
- `src/backend/msx2/vdp.c`
- `tests/vdp/v9938_vram_probe.c`

The current code is an initial direct-port prototype. It provides register writes, status reads, 17-bit VRAM pointer setup, byte reads/writes, and a provisional SCREEN 5 setup.

### Historical evidence

The research checkpoint contains openMSX 21.0 / Sony_HB-F1 test results showing:
- Exact CPU-port VRAM signatures in R#14 banks 0, 1, 2, and 7.
- Exact pointer-address signatures at bank2:0704h and bank0:1700h.
- No dummy data read was used after programming the VRAM read pointer; adding one shifted the returned stream.
- One HMMM page1-to-page0 8x8-dot transfer passed byte-for-byte (32/32 bytes) with a 0x80 row stride.

These are emulator results only. They are not a physical HB-F1 measurement. The current repository's simple probe has not yet been demonstrated to export and verify its result through a reproducible openMSX test harness.

See [Session State](SESSION_STATE.md) and [V9938 VRAM/HMMM findings](research/V9938_VRAM_HMMM_FINDINGS.md).

## Unresolved technical issue

The HMMM transfer itself passed for one test rectangle, but the source bytes read from bank2:0004h correspond to a repeated atlas motif at byte-column 8 (pixel X=16), whereas the command used SX=8 (pixel X=8). The coordinate/origin discrepancy is unresolved. Do not modify the atlas plan or attribute the issue to HMMM before running the discriminating SCREEN 5 coordinate probe described in the recovery document.

## Penguin Land code analysis

Research journal v28 identifies:
- C115h as previous input state, C113h as current input state, and C114h as the intersection/held state.
- C17Dh as a software restart/return-to-initialization request.
- Routine 2B96h as a conditional countdown-to-decimal-display service; the counter's semantic unit and exact cadence are not yet established.

Remaining analysis includes input-mask consumers, C2A7h writers, the consumers of C90Bh/C94Bh, and the conditions controlling C110h.

## Immediate priorities

1. Restore or rebuild a reproducible local z88dk/openMSX environment.
2. Replace the simplistic VRAM probe with a result-bearing diagnostic harness covering bank and pointer boundaries.
3. Implement the independent SCREEN 5 coordinate/HMMM probe.
4. Reconcile atlas origin and command SX before rerunning all 64 band0 commands.
5. Continue the ROM control/input trace only after preserving the above test harness and its outputs.
