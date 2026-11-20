# SCREEN4/G3 — Actor kernel and VBlank budget checkpoint (2026-11-20)

## Verified provenance

The user's two archive SHA-256 values match the existing handoff:
- sources: `5ffe55c0133b84e4cdf3e0ce0c8eae894c63baa52b4e0492b40fd259b4e4131f`
- offline complete: `db5b4f3dcade4e112559bdbde632c4a302e1dfac42ca2977012960ae27b52338`
- inner pinned DevLab archive: `78712aba01e884202a22fe63e8b4ca75cdfdb0ceb433a3365be6472f6de65565`

The archived already-validated streamer ROM was independently hashed to
`48b0520f696166bc70ccba75016ab2c596b387c8be178ef21731b505317d2237`.
No repetition of the previously completed 688-frame / 86-line openMSX run.

The ZIP is NOT a Git checkout and differs from remote `main` on the streamer source, gameplay contract, and streaming report. Those old files were not overwritten.

## New isolated gameplay kernel

New files: `games/PenguinLand/runtime/actor_sim.c`, `actor_sim.h`, and `tests/test_penguinland_actor_sim.py`.
- Top-left actor coordinates: 8.8 fixed-point; provisional signed integer pixels/frame velocities.
- Pixel-by-pixel swept conservative 16×16 bounding box against callback-defined 8×8 solid tiles, floor and ceiling collision detection.
- One-pixel horizontal egg push updates player and egg atomically or moves neither.
- Native GCC C99 test PASS, using `-Wall -Wextra -Werror -fsanitize=undefined`, cases for wall, floor, ceiling, passable egg push, blocked egg push.
- This is *NOT* the game's recovered physics, is not linked into a playable ROM, and has not been executed in openMSX.

File SHA-256:
- actor_sim.c: `b3de8bb51213bace13356c0b8c52e54643f040cd72d37a422f014b937301d13a`
- actor_sim.h: `c6b18d209eef7a7dd0e1b6a3ddac50f9aace0128e65160fa7dd878cfacdfb746`
- test: `b366fba7f78fb3e0ba2ac603071092c55951b9d440f3804c228054c85cbb7b0f`

## VBlank: only an analytical instruction floor, NOT a measurement

32 `OUTI` instructions take 512 Z80 T-states without setup/contended waits; a 32-byte `OTIR` requires 31×21+16 = 667 T-states (≈186.3 µs at 3.579545 MHz). Neither estimate includes VDP address setting, the existing C call/loop overhead, SAT updates, wait states or VBlank length. It is invalid to infer a measured positive margin from this calculation.

Required test: instrument the beginning/end of R#23, the 32-byte PNT transfer and sprite SAT upload. Compare row-replacement frames and ordinary frames in 50/60Hz; verify completion before active display using VDP retrace status / an emulator trace. Optimize to block transfer only if measurements demand it.

## Toolchain and baseline limitations

DevLab bundle verified; installer began building pinned z88dk 2.5 from source and was interrupted by execution timeout. No new z88dk/openMSX run or `doctor.sh` PASS is claimed.
The uploaded source's `validate-local.sh` executed 39 tests and one existing palette-asset test errored because `games/PenguinLand/assets/level01_sms_cram.bin` was missing. A GitHub file fetch of that path on `main` also returned 404. Restore only from authenticated content with original documented SHA-256 `30db728f6575e9a326f1935e823dd683c7666f45eedcc9399b01315ac9e89acd`; do not generate substitute bytes or ignore that test.

## Decision tree

1. Restore the pinned DevLab locally; establish toolchain health.
2. Measure row + SAT upload times vs VBlank. Sufficient margin → proceed; insufficient margin → optimize transfer then re-measure.
3. Connect independent moving player/egg actors to SCREEN4/G3 and test clipping/scroll wrap.
4. Replace provisional collision speeds, footprints, egg drop rules using controlled original SMS ROM traces.
5. Determine Cameel's actual idle gate and state machine before implementing a timer. The existing 60-second no-event observation does NOT identify a trigger threshold.
6. One targeted Panasonic A1-WSX test when a stabilized ROM is ready. No broad MSX2 compatibility campaign.
