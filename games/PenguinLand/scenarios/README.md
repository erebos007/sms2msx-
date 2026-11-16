# Penguin Land Gearsystem scenarios

The Penguin Land ROM registry currently contains six independent scenarios in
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

The Gearsystem MCP Lab stages the ROM once, then executes every path in
`scenario_profiles[]` sequentially. Each scenario writes its own evidence
under `ci-artifacts/gearsystem-scenario/<scenario-id>/` and is included in
the run artifact `gearsystem-mcp-<run_id>-<attempt>`.

## Verified run and evidence boundary

[Gearsystem MCP Lab #43976353057](https://github.com/erebos007/sms2msx-/actions/runs/43976353057)
completed successfully and contains all six registered scenarios. Artifact
`gearsystem-mcp-43976353057-1` contains separate reports for each scenario.
All six reports say `execution_completed`, `gameplay_validation=not_evaluated`
and contain no gameplay assertions.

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

The palette trace in run
[43974637675](https://github.com/erebos007/sms2msx-/actions/runs/43974637675)
matched four extracted 32-byte tables by SHA-256:

- 0492h (observed twice)
- 1CB0h
- 1E6Eh
- 209Ah

The 3B67h and 45E2h uploads have not yet been observed.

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
