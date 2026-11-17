# Penguin Land Gearsystem scenarios

The Penguin Land ROM registry currently contains eight independent scenarios in
`tests/gearsystem/rom_manifest.json`:

1. `start01-chimera-replay.json` — frame-accurate replay of the 1,497-row
   Chimera movie. It is an execution/replay experiment, not a gameplay test.
2. `round-select-input-probe.json` — isolated Round Select inputs from a
   reset title-screen baseline: Up, Down, Left, Right, Button 1, Button 2,
   Start.
3. `round-select-confirmation-probe.json` — compares Button 1 and Button 2
   as Round Select confirmation and level-start inputs, with delayed captures.
4. `palette-45e2-mapper-probe.json` — records mapper and VDP CRAM events
   from cold boot through level entry and extended idle, and inspects the
   45E2h palette loader region.
5. `round-select-gameplay-controls-probe.json` — isolates Button 1 and
   Button 2 after the level has entered active gameplay.
6. `gameplay-direction-probe.json` — measures left/right movement and
   coasting from identical reset baselines.
7. `palette-45e2-callsite-breakpoint-probe-v4.json` — tests the 4573h target
   and the 00D8h known-address control breakpoint.
8. `palette-45e2-continuous-startup-probe-v1.json` — keeps the 4573h breakpoint
   active across boot, Round Select and level entry, using controller press /
   release while execution continues instead of frame-stepped startup. It also
   records Gearsystem memory-area IDs for the C10Eh/C1B2h follow-up.

The Gearsystem MCP Lab stages the ROM once, then executes every path in
`scenario_profiles[]` sequentially. Each scenario writes its own evidence
under `ci-artifacts/gearsystem-scenario/<scenario-id>/` and is included in
the run artifact `gearsystem-mcp-<run_id>-<attempt>`.

## Verified run and evidence boundary

[Gearsystem MCP Lab #43977897895](https://github.com/erebos007/sms2msx-/actions/runs/43977897895)
completed successfully on commit `ef06308c09d960a70392f2ab0a90a76b06317d95`
and contains all seven scenarios registered at that commit. Artifact
`gearsystem-mcp-43977897895-1` contains separate reports for each scenario.
All seven reports say `execution_completed` and the raw reports retain
`gameplay_validation=not_evaluated` with `assertions=[]`. The post-scenario
analyzer also produced `gameplay-sprite-analysis.json` with overall status
`partial`: six sprite/movement assertions passed (stable player sprite
signature, Button 1 vertical response, Left/Right movement and release
coasting); Button 2 terrain mutation remains `not_evaluated`.

The v2 run-to-cursor probe in this artifact is **not** evidence that 4573h was
reached: although `debug_run_to_cursor` returned success, the subsequent
status was `paused=false`, `at_breakpoint=false`, PC=053Ah, and no disassembly
was recorded. The v3 asynchronous breakpoint/polling scenario ran successfully in
[Gearsystem MCP Lab #43990053156](https://github.com/erebos007/sms2msx-/actions/runs/43990053156),
but did not hit 4573h during the 12-second Round 01 gameplay window. The
breakpoint was installed successfully; the CPU was running during the poll and
was paused at PC=00D8h when the timeout ended. This is a bounded negative
observation for that gameplay window, not proof that the call site is never
executed. The v4 scenario adds a 00D8h control breakpoint. In
[Gearsystem MCP Lab #43990771808](https://github.com/erebos007/sms2msx-/actions/runs/43990771808),
the 00D8h control breakpoint was hit on the first poll while 4573h remained
unhit after the 12-second gameplay window. This validates the breakpoint and
polling mechanism; the 45E2h code path is simply not exercised in this Round 01
sequence. The latest workflow revision also publishes a separate call-site
CRAM analysis.

- A successful workflow/job means the registered scenario runner completed.
- `execution_completed` means the scripted steps ran; it does not mean the
  game behavior was validated.
- `gameplay_validation=not_evaluated` and an empty assertions list remain
  expected until explicit predicates are authored.
- Never report gameplay PASS solely from a successful Gearsystem run.

## Round Select observations

Artifact `gearsystem-mcp-43969833433-1`, report
`round-select-input-probe/report.json`, contains eight captures:

| Input | Visible result |
|---|---|
| Up | ROUND SELECT 01 → 02 |
| Down | ROUND SELECT 01 → 30 (wrap) |
| Left / Right | No visible selection change |
| Start | No visible change |
| Button 1 / Button 2 | Both progress through the confirmation transition |

The delayed confirmation probe clarifies the sequence:

1. First Button 1 enters Round Select.
2. Second Button 1 or Button 2 confirms Round 01.
3. After approximately 344–360 frames, the level-presentation screen is visible.
4. A third Button 1 or Button 2 starts the actual level. The 4-frame capture is
   black during the transition; after 30 frames the level screen is visible.

The two third-button variants produce pixel-identical 30-frame gameplay
captures. Thus either button can start the level in this observed path.

## Active gameplay controls

The gameplay-control probe in run
[43975265725](https://github.com/erebos007/sms2msx-/actions/runs/43975265725)
starts from the same level baseline and tests each button separately:

- Button 1: Penguin enters an airborne/jump animation.
- Button 2: Penguin enters the digging animation.

This corrects the previous working note, which had these two assignments
reversed. The mapping agrees with the published
[Penguin Land guide](https://gamefaqs.gamespot.com/ps5/487752-like-a-dragon-pirate-yakuza-in-hawaii/faqs/81725/sega-master-system-games).
The screenshots are exploratory evidence; assertions have not yet been added.

The gameplay-direction probe in run
[43976353057](https://github.com/erebos007/sms2msx-/actions/runs/43976353057)
shows both directions move Penguin as expected. With 30-frame holds, the
detected sprite center moves approximately 24 pixels left or right from the
baseline; during the following 30-frame release interval it drifts a further
roughly 6–7 pixels in the same direction. This is consistent with horizontal
momentum/coasting. The values are visual sprite-position estimates, not
cycle-exact movement measurements.

## CRAM and mapper trace findings

The post-scenario analysis in run
[43977897895](https://github.com/erebos007/sms2msx-/actions/runs/43977897895)
found four complete 32-byte transfers in its retained trace: one unmatched
transfer, `palette_0492.bin`, `initial_cram.bin` (source 1E6Eh), and
`palette_209A.bin`. This particular run did not observe `palette_1CB0.bin`,
`palette_3B67.bin` or `palette_45E2.bin`. An earlier independent trace
[43974637675](https://github.com/erebos007/sms2msx-/actions/runs/43974637675)
matched 0492h, 1CB0h, 1E6Eh and 209Ah. These trace windows differ; absence
from the later retained trace is not evidence of a game regression.

Gearsystem reports the six 8 KiB mapper segments. Across the captured mapper
events, segments 002/003 (CPU window 4000h–7FFFh; Sega 16 KiB bank 1) remained
constant while writes to FFFFh changed the 8000h–BFFFh window. This confirms
the bank-1 mapping during observed startup/level entry. It does not prove that
the exact call at 4573h executed or that palette_45E2.bin was uploaded.

The trace parser `tools/analyze_gearsystem_palette_trace.py` correlates
32-byte CRAM writes with hashes in
`assets/initial_vdp_extraction_manifest.json` and reports mapper-window
stability. Five unit tests cover the parser. A post-scenario Gearsystem
workflow step has been added to emit `palette-trace-analysis.json`; inspect
the first run using that step before treating the generated summary as CI
evidence.

## ROM handling and CI extraction gate

The ROM is fetched from the private `sms-roms` Release, hash-checked, staged
in the ephemeral runner and deleted after execution. Never commit or upload
the original ROM.

Before launching Gearsystem scenarios, the workflow runs the hash-pinned
initial VDP extractor against the staged ROM and checks the generated
manifest against `assets/initial_vdp_extraction_manifest.json`. Only the
JSON provenance report is retained in the Actions artifact; no ROM or
extracted binary asset is uploaded.


## 2026-11-17 debugger-probe correction

The original `palette-45e2-callsite-breakpoint-probe.json` used
`debug_step_frame` after installing an execution breakpoint. That does not
prove that the CPU stopped at the breakpoint; the report showed PC=00D8h and
the breakpoint remained enabled.

The v2 `debug_run_to_cursor` experiment also failed to establish the target:
the tool returned success, but the subsequent debugger state was running at
PC=053Ah, not paused at 4573h. The v3 scenario used an explicit execution
breakpoint plus asynchronous `debug_continue` and bounded polling; it did not
hit 4573h in the Round 01 gameplay window. The v4 scenario adds a known
00D8h control breakpoint to establish that the breakpoint/polling mechanism
itself works. Do not claim 45E2h execution until the v4 artifact shows PC=4573h,
HL=45E2h, a successful step-over, and the matching 32-byte CRAM hash.


## Static gate for the 45E2h upload

The 4573h CALL is guarded by two state conditions in the routine at 454Ah:
`C10Eh != 0` and `C1B2h == 0`. The code at 0181h initializes C10Eh and
tests port DDh under two writes to port 3Fh; the 457Fh path maintains a
C1B2h/C1B3h latch/countdown. These are static findings, not yet correlated
with runtime RAM values. See
[45E2h call-site gating analysis](../research/PALETTE_45E2_CALLSITE_GATING_2026-11-17.md).

The next probe should read C10Eh, C1B2h and C1B3h from Gearsystem CPU memory
after reset, Round Select and level entry, and keep the 4573h breakpoint active
during continuous startup execution. Do not force these variables.


## Latest CRAM analysis artifact — run 43990784891

The latest Gearsystem artifact includes both analysis outputs:

- `palette-45e2-mapper-probe/palette-trace-analysis.json`: four complete
  32-byte transfers, three matched assets (`initial_cram.bin`,
  `palette_0492.bin`, `palette_209A.bin`) and one unmatched transfer.
  It records 126 mapper events and stable 8 KiB segments 002/003 in the
  4000h–7FFFh CPU window.
- `palette-45e2-callsite-breakpoint-probe-v4/palette-trace-analysis.json`:
  1,000 retained trace lines, zero complete CRAM uploads and zero mapper
  events in the 4573h observation window. The 45E2h asset remains unobserved.

The latter is a bounded negative observation, not evidence that the table is
unused globally. See the static branch predicates in
[PALETTE_45E2_CALLSITE_GATING_2026-11-17.md](../research/PALETTE_45E2_CALLSITE_GATING_2026-11-17.md).


## Continuous startup breakpoint probe

The v1 continuous-startup scenario is intended to close an evidence gap in the
earlier Round 01 probes: their startup used `debug_step_frame`, which may pass
an execution breakpoint without stopping. The new scenario uses
`debug_continue` between phases and presses/releases Button 1 while the CPU is
running. It captures post-step trace snapshots when 4573h is reached and
enumerates memory areas for a subsequent read of C10Eh, C1B2h and C1B3h.
