# Penguin Land — optional gameplay trace + 16-bit egg WORLD Y (Agent A, 2026-11-23)

## Scope and provenance

Base: integrated `main` commit `ae9650a539f26bc39930d2f3c8116017d2b058a5` (PR #46 already merged). No renderer, mapper or VBlank rewrite. Opt-in trace is deliberately not an alternative gameplay engine. The H28 state12→13 gate remains the source-backed original adapter; state13 movement and class-mask contact are **provisional**.

## Gameplay change: correct the preview egg's world-coordinate bounds

The old `pl_preview_egg_y` was `uint8_t`. The test `foot>=880` could never be true (`foot<=264`) and Y wrapped to zero beyond 255. The 32×110 class plane could therefore be sampled at incorrect rows, and egg SAT was fed an 8-bit WORLD Y.

The preview now maintains `pl_preview_egg_world_y` as `uint16_t`, tests `foot<880` before indexing the class plane, clips both probe X coordinates to 0..255, and latches `pl_preview_egg_grounded` on terrain contact or world boundary. SAT uses this 16-bit WORLD Y. `pl_preview_egg_y` remains **legacy low-byte telemetry only** for backwards compatibility with the PR46 D800 test. The real H28 branch and the existing successful Y80→Y103 slice are unchanged; no claim of original SMS state13 gravity/solidity is made.

## Optional telemetry

Enable `SMS2MSX_GAMEPLAY_TRACE=1` together with `SMS2MSX_B2_LIVE=1` and `SMS2MSX_EGG_PLAYABLE=1`. If absent, `playable_trace.c` is not compiled and no trace call exists. No BIOS, VRAM, disk or serial writes in telemetry. All writes occur in gameplay preparation outside the VBlank critical section. A bounded 64-byte volatile snapshot and 16×12-byte circular event buffer are allocated in ordinary MSX RAM. Obtain their linker-map symbols `_pl_trace_snapshot` and `_pl_trace_events` instead of assuming fixed RAM addresses. The consumer must reject snapshots with odd sequence byte `[2]` or torn sequence.

### Snapshot wire schema version 1

Offsets are byte indexes in `pl_trace_snapshot[64]`, little endian. The player uses its **actual** signed 8.8 from `actor_sim`; its existing signed integer velocities are exactly converted to signed 8.8 by `vx*256` / `vy*256` and explicitly tagged provisional. Egg X 8.8 is actual source-format H28 data. Egg WORLD Y is integer pixels; egg Y 8.8 and velocities are **not available**, represented as `null` in JSON.

| Offset | Data |
|---|---|
| 0..4 | Magic A7, version 1, even snapshot sequence, gameplay `tick` u16 |
| 5..10 | Consumed stick, Button1, Button2, scroll pixels u16, event bitmask |
| 11..15 | H24 accept count, H23 phases, egg state/outcome, grounded preview |
| 16..34 | Player ID/type/state=FF unavailable, signed x_fp/y_fp (32-bit), vx_fp/vy_fp (16-bit), world_x/y (16-bit) |
| 35..43 | Egg ID/type/state, x_fp u16, WORLD y pixels u16, unavailable velocity sentinel FF FF |
| 44..50 | H28/foot left and right returned WORLD classes (FF unknown), left probe X, probe WORLD Y, H24 action/H23 status |
| 51..52 | Event ring next-write index and committed scroll top row |

Each event entry is 12 bytes: tick u16, event code (1=H24 accepted, 2=H23 WORLD mutation, 3=H28 egg state change, 4=preview egg WORLD contact), actor ID, `from`, `to`, returned class (FF unavailable), world X, world Y u16, auxiliary event value and A7 validity marker. H24/H23 event world_x/world_y identify the actual class20 macrocell origin, not the player position. Six H23 phase classes are 60h for phases1–4, 00h for phases5–6. A class or actor state absent in the original runtime is explicitly marked unavailable, never inferred from an art tile ID.

## Reproduction

From a complete verified checkout and pinned DevLab:

```sh
export SMS2MSX_ORIGINAL_SMS_ROM=/private/PenguinLand.sms
SMS2MSX_PLAYABLE_MAPPERS='ASCII8 ASCII16' SMS2MSX_B2_LIVE=1 \
 SMS2MSX_EGG_PLAYABLE=1 SMS2MSX_GAMEPLAY_TRACE=1 \
 sh tools/mapper/build_level01_playable.sh
```

Read exact addresses of `_pl_trace_snapshot` and `_pl_trace_events` from each mapper `.map`. Export `TRACE_SNAPSHOT_ADDR`, `TRACE_EVENTS_ADDR`, `TRACE_SNAPSHOT_OUT`, `TRACE_EVENTS_OUT`, `SMS2MSX_ROOT`, `PROBE_OUT`, `PROBE_SCENARIO` and run `tests/openmsx/trace_penguinland_egg_playable_replay.tcl` under openMSX 22.0 using the existing position-guarded PR46 replay on C-BIOS or Sony HB-F1. Decode with `python3 tools/mapper/decode_playable_trace.py snapshot.hex events.hex msx.json`. Compare to *real* B-supplied SMS events with `python3 tests/compare_gameplay_events.py sms.json msx.json --sync-event H24_BUTTON2_ACCEPT`. The first shared H24 event is the synchronization anchor; each emulator's tick remains independent. A different SMS event naming convention requires an explicit `--sync-event` selection and compatible event schemas.

## Evidence, test scope and limitations

Native `gcc -std=c99 -Wall -Wextra -Werror -fsanitize=undefined` test exercises an H28 **stub**, trace layout, H24/H23 events, egg Y passing 255 without wrapping, bottom-of-WORLD contact and terrain contact. Python comparator and decoder have tests. This is **not** evidence of a new SMS-equivalent egg physics law. openMSX compilation and actual trace capture are to be recorded separately and must not be marked PASS until performed. The previous PR #46 ASCII8/ASCII16 ROMs remain the last emulator-validated binaries. No original SMS ROM or Sony system ROM is tracked in GitHub.

## RE follow-up for Agent B, only if it blocks gameplay

For state13 gravity/contact: provide original SMS C440 egg state13 tick samples of world Y (with scroll C15B), collision probe addresses/classes, collision-stop condition, and source Z80 branch/velocity values. This will allow replacement of provisional 1 px/3 updates and class-mask solidity without speculative constants. No H32 exploratory campaign requested.