# SMS2MSX — Configurable 16-byte recovery pacing (2026-11-21)

Baseline `main`: `d7861ef05d92bd7141f5860eb392ec323b49098b`. Experiment performed **locally** with the existing DevLab: z88dk 2.5, openMSX 22.0, C-BIOS MSX2/V9938/128 KiB VRAM. **No GitHub Actions invoked.**

## Engineering problem

The existing safe full-ring recovery uploads 32 PNT rows in four 8-byte chunks per row, resulting in 128 VBlank transactions before recovery completes. This is safe for tested WORLD revision races but freezes camera progress for too long. A local SAT/PNT experiment tested a **selectable 16-byte recovery chunk**, leaving normal streamed rows at 8 bytes and dirty single-cell uploads unchanged. No claims are made about sound/AI/collision CPU budgets or physical V9938 margins.

## Implementation

- `games/PenguinLand/runtime/pnt_chunk_upload.{c,h}`: `pl_pnt_chunk_begin_limited(..., chunk_bytes)` accepts **8 or 16**; `pl_pnt_chunk_begin` retains the original default **8**. The per-transaction size is held in `chunk_bytes`, used consistently by `peek` and `ack`. Only the final ACK allows the parent PNT scheduler commit. `abort` resets the transaction.
- Combined MegaROM diagnostic `tests/vdp/screen4_g3_banked_mutable_sat_chunk_probe.c`: compile-time `SMS2MSX_TEST_RECOVERY16` uses 16 bytes **only for RECOVERY**, including retry after a concurrent WORLD edit. ROW remains 8. The deterministic race injection triggers after the first 16 bytes of a recovery row rather than after the first 8.
- Runner `tools/mapper/run_level01_banked_mutable_sat_chunk.sh`: `SMS2MSX_MUTABLE_SAT_RECOVERY16=1` enables the variant; **default 0** preserves 8-byte recovery. It can be combined with `SMS2MSX_MUTABLE_SAT_RACE=1`. `SMS2MSX_MUTABLE_SAT_REQUIRE_VBLANK=1` turns on a strict zero-negative-samples gate.
- Independent VRAM checker `tools/mapper/verify_mutable_sat_chunk.py`: differentiates correctness of memory contents from timing headroom. An S#2.VR negative sample is reported as `timing_check LIMIT_EXCEEDED`, not incorrectly reported as corrupted VRAM. Strict mode fails if any sample is negative.
- `tests/test_pnt_chunk_upload.py` now covers both 4×8-byte and 2×16-byte PNT transfers, plus invalid chunk length.

**No global replacement of `OTIR` with `OUTI`; no change to SCREEN 5.** `OUTI×8` remains experimental as a per-game compile-time policy for 8-byte transfers; 16-byte recovery uses the existing generic prepared upload, currently `OTIR`.

## Reproduction

From a valid checkout with the pinned DevLab:

```sh
# Default regression (existing 8-byte recovery):
SMS2MSX_MUTABLE_SAT_RECOVERY16=0 SMS2MSX_MUTABLE_SAT_REPEAT=1 \
 sh tools/mapper/run_level01_banked_mutable_sat_chunk.sh
# 16-byte recovery, normal load:
SMS2MSX_MUTABLE_SAT_RECOVERY16=1 SMS2MSX_MUTABLE_SAT_REPEAT=1 \
 sh tools/mapper/run_level01_banked_mutable_sat_chunk.sh
# Two deliberate WORLD edits in partially written PNT rows:
SMS2MSX_MUTABLE_SAT_RECOVERY16=1 SMS2MSX_MUTABLE_SAT_RACE=1 \
 SMS2MSX_MUTABLE_SAT_REPEAT=1 \
 sh tools/mapper/run_level01_banked_mutable_sat_chunk.sh
# Optional strict budget gate:
SMS2MSX_MUTABLE_SAT_RECOVERY16=1 SMS2MSX_MUTABLE_SAT_REQUIRE_VBLANK=1 \
 SMS2MSX_MUTABLE_SAT_POLICIES='outi8' \
 sh tools/mapper/run_level01_banked_mutable_sat_chunk.sh
sh devlab/validate-local.sh
```

All tests run locally. ROM output is 128-KiB ASCII8/ASCII16; independent openMSX debugger captures check a 1,024-byte final PNT ring, 5,760 G3 pattern/color bytes, 128-byte SAT and 48 bytes of Sprite Mode 2 colors. Two input mutations occur after a partial ROW and after partial RECOVERY upload (one at >16 recovered rows).

## Recorded results

| Scenario | 8-byte recovery | 16-byte recovery | Difference |
|---|---:|---:|---:|
| No revision race, total frames | 820 | **755** | −65 |
| Two concurrent revision edits, total frames | 1,012 | **852** | −160 |
| VRAM PNT mismatches | 0 / 1,024 | 0 / 1,024 | None |
| G3 mismatches | 0 / 5,760 | 0 / 5,760 | None |
| SAT / sprite colors | Exact | Exact | None |

For the **16-byte recovery** experiment:

| Case | ASCII8 OTIR | ASCII8 OUTI×8 | ASCII16 OTIR | ASCII16 OUTI×8 |
|---|---:|---:|---:|---:|
| No race: positive S#2.VR / 755 | 754 | **755** | 753 | **755** |
| Two races: positive S#2.VR / 852 | 850 | **852** | 851 | **852** |

Local repeat proof: two independent runs of the **two-race OUTI×8 16-byte recovery** configuration were byte-identical across ASCII8/ASCII16: 48-byte result SHA-256 `041a88c17c8f04c79dd9964c9c7bf740633274ded8bf7ebb8384ef57a2899dee`. Independent PNT/G3/SAT/color readbacks were exact. A full no-race and race matrix was also recorded; later re-run of the matrix was interrupted after seven of eight cases, so the previous complete pass plus the later partial confirmation are the correct provenance. Do not claim eight new successful runs for that interrupted repetition.

After checker correction, the original 8-byte default was rebuilt and passed on both mappers and policies for VRAM integrity; the **S#2.VR margin varies with code layout** (including 1–2 negative checks for OTIR). The host suite `sh devlab/validate-local.sh` passes **45 tests**. Strict checker was checked against existing 16-byte race captures: it accepts a zero-negative OUTI×8 result and rejects an OTIR result with two negatives.

## Interpretation and limitations

- **Observed**: reconstruction over 16-byte chunks can reduce camera stall; memory checks remain exact under tested conditions. The per-row recovery transfer count falls from four to two.
- **Not proven**: that S#2.VR samples fully quantify VBlank timing margin, physical V9938 port pacing with OUTI×8, or absence of visible artifacts while a partially reconstructed row is on screen.
- **Not modelled**: PSG audio, actual enemies, collisions, compound multicolour sprites, dynamic palette, and their CPU/interrupt consumption. A 64-frame recovery still implies about a second at 60 Hz if the camera is frozen. This is not adequate as a final gameplay UX.
- **Policy**: keep 8-byte recovery as default for safety; enable 16-byte recovery per game/probe only when workload and timing checks justify it. Neither variant should be imposed globally.

**Next**: instrument intermediate VRAM during recovery and design a non-blocking or shadow-buffered approach, then allocate real CPU budget for gameplay/PSG and implement movement/egg/Cameel. Continue ordinary tested commits on `main`; all five workflows must stay manual-only.
