# Penguin Land — H23/H24/H28 trace contract alignment (Agent A)

**Status:** implementation + host/tests complete; **draft PR pending actual new Z80 ROM builds**. Base: `main` after merged PR #48 (`b8b6be550c2420fb64247224d16239b6472bb71a`).

## Sources and provenance

- Agent B supplied `SMS2MSX_AgentB_TraceContract_H23_H24_H28_20261123(1).zip`, SHA-256 `fbd0eacb38eaef9c62e4979e1c341e087261cb1a8ef302ae7211f204ae6ff432`.
- B's nine-row reference `sms_h23_h24_h28_sparse_reference.jsonl`, SHA-256 `238900f6bf7a16b88ac0a3a6c88c71ac40f2b6146e52acadeb730a8506aca953`. The package does **not** contain an executable Gearsystem run; it is an independently documented sparse event oracle.
- Existing **real** openMSX 22.0 Sony HB-F1 ASCII8 RAM/event dump was recovered from PR #48 acceptance ZIP (`SMS2MSX_PR48_ExactHEAD_Acceptance_20261123.zip`); its raw snapshot and event ring are fixture inputs, *not* fabricated/replayed.
- No ROM SMS or machine BIOS is included in this PR.

## Implementation: no new RAM buffer

1. **Trace V2**, still 64-byte RAM snapshot + 16 × 12-byte events: H23's event class is now read from the 2 × 2 logical WORLD class array **after** the service has reported a successful write. Four values must agree and coordinates must be in bounds, otherwise `0xff` encodes unavailable. This replaces the former `phase >= 5 ? 0x00 : 0x60` speculation. `expected_class` remains a separate, *derived* decoder field, never presented as committed.
2. **H28**: the existing state transition event *already* contains left-class (`e[6]`), right-class (`e[10]`), egg X center (`e[7]`) and the WORLD Y at entry (`e[8:9]`). The V2 decoder exposes these as two `egg-left` / `egg-right` probes at `X±5` **at the transition tick**, independent of the terminal snapshot's later foot probes. The latter remain visible and clearly distinct.
3. `frame=null`, `service_index=null`, `sample_phase=after_gameplay`. Tick still increments in `pl_trace_capture()` following `pl_gameplay_step`, `pl_b2_live_step_bios`, and `pl_preview_egg_tick`, before PNT/SAT, VBlank and VRAM. This is an MSX2 post-gameplay tick, not the SMS boundary frame. For H23/H24 record positions the wire stores WORLD tile coordinates; V2 decoder exposes both tile and pixel equivalents.
4. Decoder accepts legacy V1 and V2, and **does not treat V1's phase-derived class as committed proof**. New recorded class provenance is `observed_msx2` only for V2 validated readback. Preview state13 contact uses `implementation_status=provisional_msx`; `causal_status=pending` stays within B’s enumerated causal-status vocabulary.
5. A separate small comparator aligns on `H24_BUTTON2_ACCEPT` and compares ordered H23 phase 1→6 and H28 12→13 events, independent of tick/frame arithmetic. A missing future SMS milestone is reported as `incomplete_capture_or_unimplemented` (not an unwarranted measured first divergence).

### Actual comparison from B oracle and previous real PR #48 trace

The following **eight logical milestones align in order**, independently of timebases:

| SMS frame | MSX tick HB-F1 ASCII8 | Logical event |
|---:|---:|---|
| 2809 | 83 | H24 accept |
| 2811 | 85 | H23 phase1 |
| 2823 | 97 | H23 phase2 |
| 2835 | 109 | H23 phase3 |
| 2847 | 121 | H23 phase4 |
| 2859 | 133 | H23 phase5 |
| 2859 | 133 | H28 egg 12h→13h |
| 2871 | 145 | H23 phase6 |

H28 transition event contains **actual runtime-sourced** probes `(98,80)=0x00` and `(108,80)=0x00`; their event tick is 133. Terminal snapshot has foot probes at Y112 instead and **must not** be used as proof of the earlier H28 guard. All six historical V1 H23 committed classes remain **unverified**: existing values were phase-derived, not measured. First additional SMS reference milestone at frame2876 is egg 13h→12h. The prior MSX event capture has no corresponding transition: **observational coverage gap**, not proof of equal elapsed time or of a specific causal mismatch. Comparison JSON: `H23_H24_H28_PR48_COMPARISON.json`.

## Test execution and limitations

- Locally executed: `python3 -m unittest discover -s tests -v` — **16/16 PASS**. Includes B's nine-row source fixture, decoding an actual archived openMSX RAM event ring, synthetic first-divergence checks, V1/V2 version distinction and C99 `-Wall -Wextra -Werror -fsanitize=undefined` host integration tests.
- The C host-only fixture uses minimal headers to isolate the trace/egg modules and stubs H28 decision; it is **not** evidence of a real Z80 link or authentic SMS physics. It additionally checks that a mismatched 2×2 array yields unknown class rather than a false positive.
- **Not yet executed for these V2 changes**: z88dk ASCII8 and ASCII16 ROM link; bank4 margin; new openMSX V2 RAM capture; no-option byte equality; physical V9938. PR remains draft until those acceptance checks. Historical PR48 emulator PASS proves baseline only.
- The 16-event ring is bounded: after more than 16 events old entries are overwritten. H24 guard rejection and H28 actor-overlap guard reasons are not yet captured. State13 gravity/contact is still an MSX2 preview.

## Reproduce the source comparison

```sh
python3 tools/mapper/compare_sms_msx_h23_h28.py \
 tests/fixtures/sms_h23_h24_h28_sparse_reference.jsonl \
 docs/reports/H23_H24_H28_PR48_DECODED_REAL_TRACE.json
python3 -m unittest discover -s tests -p 'test_trace_contract_h23_h28.py' -v
```

**Next functional step after diagnostics:** integrate B's state13 source evidence and the state13→12 return with an independent gameplay test, *not* H32. Keep ASCII8 and ASCII16 compatible and preserve previous C-BIOS/HB-F1 tests.

### Cross-check all eight archived PR48 RAM captures

The updated decoder and event comparator have now been applied **offline to all eight genuine PR48 trace buffers** (no new openMSX executions). For the four **action** traces (HB-F1/C-BIOS × ASCII8/ASCII16), all eight comparable milestones align by event order; six historical H23 classes in each trace remain unverified because V1 encoded expected, not committed. Four **control** traces have no Button2 acceptance anchor and therefore are **not applicable to B's action-only SMS oracle**, not four gameplay divergence cases. See `H23_H24_H28_PR48_8_RUN_COMPARISON.json`.