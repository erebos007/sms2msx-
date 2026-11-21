# SCREEN 4/G3: OUTI×8 selected by default (2026-11-21)

## Decision and scope

As requested, the **SCREEN 4/G3** eight-byte PNT transfer policy now selects the experimentally faster eight-unrolled-`OUTI` path by default. This is a **per-backend choice**, not a change to the generic MSX2 default or to SCREEN 5. The generic `src/backend/msx2/vdp_transfer_policy.h` continues to select `OTIR` unless a caller explicitly opts in.

A new `src/backend/msx2/screen4_g3_transfer_policy.h` defines `SMS2MSX_VDP_TRANSFER8_STRATEGY=1` **only when no explicit override exists**, then delegates to the existing shared transfer-policy implementation. Consequently `-DSMS2MSX_VDP_TRANSFER8_STRATEGY=0` remains a zero-runtime-overhead fallback to `OTIR`. Fixed 16-byte recovery writes continue to use the prepared generic transfer, not eight-byte unrolled OUTI. Existing `SMS2MSX_MUTABLE_SAT_RECOVERY16=1` is a separate *opt-in* for the recovery scheduler.

The combined SCREEN 4/G3 MegaROM probe includes the new policy directly; the runner recognizes `g3default` (no preprocessor override), `otir` (explicit strategy 0) and `outi8` (explicit strategy 1). Runner's default pair is `g3default otir` to keep a reference regression. No new runtime strategy branches or extra dispatch costs.

## Reproduction

Use the existing DevLab z88dk 2.5 and openMSX 22.0, C-BIOS MSX2 with 128 KiB VRAM; no system installation or GitHub Actions:

```sh
SMS2MSX_MUTABLE_SAT_POLICIES=g3default SMS2MSX_MUTABLE_SAT_REPEAT=1 \
 SMS2MSX_MUTABLE_SAT_RECOVERY16=1 SMS2MSX_MUTABLE_SAT_REQUIRE_VBLANK=1 \
 sh tools/mapper/run_level01_banked_mutable_sat_chunk.sh

SMS2MSX_MUTABLE_SAT_POLICIES=g3default SMS2MSX_MUTABLE_SAT_REPEAT=1 \
 SMS2MSX_MUTABLE_SAT_RACE=1 SMS2MSX_MUTABLE_SAT_RECOVERY16=1 \
 SMS2MSX_MUTABLE_SAT_REQUIRE_VBLANK=1 \
 sh tools/mapper/run_level01_banked_mutable_sat_chunk.sh

SMS2MSX_MUTABLE_SAT_POLICIES=otir SMS2MSX_MUTABLE_SAT_REPEAT=1 \
 SMS2MSX_MUTABLE_SAT_RECOVERY16=1 \
 sh tools/mapper/run_level01_banked_mutable_sat_chunk.sh

sh devlab/validate-local.sh
```

The runner selects the same synthetic three mobile SAT actors, mutable PNT ring, deliberate dirty overflow, scrolling, pattern/color sectors and independent openMSX VRAM readback previously validated. This is NOT authentic Penguin Land gameplay.

## Direct observed results

| 16-byte recovery configuration | ASCII8 | ASCII16 |
|---|---|---|
| G3 default, no race | 755/755 VBlank checks positive | 755/755 |
| G3 default, two concurrent WORLD revision edits | 852/852 | 852/852 |
| Explicit OTIR fallback, no race | 754/755 | 753/755 |
| PNT ring 1024 bytes / G3 patterns+colors 5760 bytes | 0 mismatches | 0 |
| Sprite SAT 128 bytes and color table 48 bytes | Exact | Exact |

Two mapper outputs agree for each default scenario, including full 48-byte result SHA-256:
- G3 default, no race: `504fbac307d8e915e9405fea2a83211b55ef1bcb397b660b33b2dc6e94800a58`.
- G3 default, two races: `041a88c17c8f04c79dd9964c9c7bf740633274ded8bf7ebb8384ef57a2899dee`.
- PNT: `06e9ab9514aced1dc25989b750f73f314e2a6bdf9a0ebbe471760e6cf8f15c92`.
- G3 patterns: `bb274b503ac935ef491e7f0473ea164a73d022ca0c267635c4a9d956c273819b`.
- G3 colors: `fc3b5cab4ac842c2c66fed2b026f144ebfdeae8684cbc65b311bc9620594dc75`.
- SAT: `1ee86ab7ccb160396af977ec788d2c8d47c08d6971e4d6816e5689d412516b06`.
- Sprite colors: `800767bf91ca1604b3534a8bf3ae3922da69a203df8635b6d4effb84af64657c`.

At the end of the local verification, **48 host tests** passed, including tests asserting generic backend OTIR default, G3 OUTI default, explicit G3 OTIR fallback and invalid override rejection.

Original experiment log SHA256:
- Default no race: `0a81ddd1b1a5d1e0eb95563f514d4960b6ea9a698a05f988a24331c13a6c1ec9`.
- Default race: `4d138f979c55e817319fcbd5c09168c9e06c395cbf90d1c5718a209125af7906`.
- OTIR fallback: `d5ac7ee0393f8beb46dd91202d424154ad4906b3704b7e9ef887a02523e6b812`.
- Host tests: `414b358fa31330afa477ba3da4641208323bb4e2d97d85e9620fdd453d3b4453`.

Tested default no-race 128 KiB ROM SHA256: ASCII8 `11cff0f83db7832d2ad94891190eb075ec107fc44e2b6b0f366af70188a4c720`, ASCII16 `d91fbc9dfe42e7d2e8309acc26549df7bec0000805589800a0e08d3e7a4cdf3f`.

## Risks and next point

The user-requested G3 default is supported by **local emulator results**, not by physical V9938 port pacing measurements. Writing to 98h every 16 Z80 T-states may not have identical behavior on all systems, or at all raster phases. Keep explicit OTIR fallback until targeted physical validation. S#2.VR is a coarse indicator, NOT a precise available-T-states measurement or proof of no dropped video frames. Neither sound, input, enemy AI, collision logic nor compound colored sprites are represented by the synthetic load; budget must be remeasured as gameplay is implemented.

Next: intermediate VRAM capture and nonblocking/hidden recovery of the PNT ring (current 16-byte recovery still needs 64 VBlank transactions); then authentic Penguin Land movement, egg, Cameel and PSG integration. Do not introduce a HUD. Commit tested work on `main`; keep all five workflows `workflow_dispatch` only.
