# Penguin Land MSX2 — Level 01 interactive preview

Date: 2026-11-21
Status: **interactive preview**, not yet a fully faithful or complete game vertical slice.

## Objective and architecture

First ROM with live controls, movement, jumping, grounded detection, basic 16x16 WORLD collision and R#23 camera scrolling in actual Level 1 SCREEN4/G3 assets. This is a production-path consumer of the existing WORLD/PNT scheduler/chunked uploader, Sprite Mode 2 SAT writer, banked level resources, VDP burst primitives, and `actor_sim`/`world_collision` modules. It is not a new standalone renderer.

Entry: `games/PenguinLand/runtime/level01_playable.c`.
Build: `tools/mapper/build_level01_playable.sh`.
Tests: `tests/vdp/capture_penguin_playable.tcl`, `tests/vdp/capture_penguin_jump.tcl`, `tools/mapper/verify_level01_playable.py`.

Input: MSX keyboard cursor Left/Right (or joystick port 1), space/joystick button 1 to jump. No HUD. Test harness uses `keymatrixdown 8 128` (right) and `keymatrixdown 8 1` (space). The emulator trace is read from RAM `D800h` with marker `C7h`.

## Reused resources and limitations

- The genuine offline-extracted Level 1 map is 32×110 8×8 tiles; G3 patterns/color tables, bank-3 asset staging and 32×32 rolling PNT are reused.
- The MSX sprite is a temporary 16×16 two-frame silhouette, **not source-extracted authentic SMS animation**.
- Provisional collision solidity: palette-independent tile IDs 0..4 passable, other IDs solid. This is conservative and deliberately **not claimed authentic**. Some player routes and platform behavior may differ significantly from SMS original.
- Horizontal speed, gravity and jump velocity are provisional until measured against the original SMS actor C400h. Current code uses horizontal ±2 px/frame, jump -6 px/frame, gravity +1 every three frames, clamp +4 px/frame and simple two-frame input-release inertia. These are **testable assumptions**, not reverse-engineered constants.
- Camera uses player Y as interim follow target; the SMS reference tracks a distinct secondary actor (likely egg), so the final camera behavior must change with egg integration.
- Tile editing, egg pushing, Cameel AI, PSG, loss/win transitions and original art are not yet integrated. `PL_NO_EGG_PUSH` omits unused egg-pushing code only from this first constrained ROM build; default actor module still contains the tested push function.
- No new VDP optimization or interrupt vector change was introduced. Physical V9938 timing remains unverified.

## Local build evidence

The sandbox could not clone GitHub directly because DNS access to github.com was unavailable. The local workspace was reconstructed from the existing offline project snapshot and the supplied 2026-11-21 mutable/SAT handoff archives, **not a byte-identical checkout of the newest GitHub main**. The production entry is additive; existing APIs are retained. A new build from GitHub main is required before claiming full branch parity.

Toolchain: z88dk 2.5, isolated Bison 3.8.2/Flex 2.6.4/Modern::Perl, openMSX 22.0 with C-BIOS MSX2 128 KiB VRAM profile. z88dk-z80asm was completed locally after compiling its unusually large generated C source at `-O0`, avoiding expensive `-O3` compilation. No GitHub Actions.

Each mapper's ROM is **131072 bytes** and the fixed code ends below the conservative limit `0x5F00`:

| Mapper | `__CODE_END_head` | ROM SHA-256 |
|---|---|---|
| ASCII8 | `0x5D41` | `f17d692caa1a5cf6a30b6fcfaf16d03dd8fc539b6f6b9379f23a359549c3d02e` |
| ASCII16 | `0x5D22` | `d1d8e4f370bc5334ed71c25a68f62f1e7f6b8ab8e716ff7ee036e0e38711a78e` |

The existing synthetic mutable/SAT probe was separately recompiled and validated before gameplay edits: ASCII8 OUTI×8, 820/820 VBlank positive, PNT 0/1024 errors, G3 0/5760, SAT/color exact.

## openMSX functional verification

Automated keyboard-injection + independent RAM capture was run **once per mapper per scenario** (two scenarios, four emulator sessions total). Both mappers passed:

| Scenario | Before | During/after | Observation |
|---|---|---|---|
| Right held | x=176, y=96, grounded=1 | x=240; input code 3 | Horizontal input reaches simulation and sprite world coordinates |
| Descent and scrolling | scroll=0 | scroll=32 px after release | R#23 world camera movement with PNT scheduler |
| Jump | y=96, grounded=1 | y=81, grounded=0; button=255 | Rising arc and trigger edge |
| Landing | y=81 airborne | y=96, grounded=1 | Landing/collision contact restored |
| Frame integrity in captures | marker `C7h` | `pending_failures=0`, `line_overrun=0`, `sprites=1` | No detected scheduler failure/VBlank overrun in these particular samples |

Host C collision regression: `python3 -m unittest discover -s tests -p test_actor_floor_and_push.py -v` -> 1/1 PASS with native GCC/UBSan.

**Caveat:** a snapshot with zero accumulated VBlank overruns is not equivalent to exhaustive per-frame integrity or physical V9938 certification. Live camera/PNT ring readback was not independently compared after each gameplay frame. The original SMS collision classification and movement equations remain unverified.

## Next engineering milestones

1. Build the committed production source against an exact checkout of GitHub `main` and rerun both mapper scenarios.
2. Replace temporary silhouette with source-derived player sprite patterns and animation states; establish animation-to-action timing from SMS evidence.
3. Recover tile collision semantics from SMS runtime logic/trace; replace the provisional table and run discriminant wall/floor/ledge cases.
4. Add genuine brick destruction via WORLD dirty mutations, then egg physics and player/egg interactions. Switch follow logic to the secondary actor as SMS control-flow evidence demands.
5. Integrate Cameel and audio, measure combined frame budget, and perform one targeted Panasonic A1-WSX test when ready.

No HUD and no GitHub Actions. Commit source changes and update `NEXT_SESSION.md`, `docs/SESSION_STATE.md`, `docs/PROJECT_STATUS.md`.
