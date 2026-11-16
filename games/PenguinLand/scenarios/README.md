# Penguin Land Gearsystem scenarios

The Penguin Land ROM registry currently schedules two independent scenarios in
`tests/gearsystem/rom_manifest.json`:

1. `start01-chimera-replay.json` — frame-accurate replay of the 1,497-row
   Chimera movie. It is an execution/replay experiment, not a gameplay test.
2. `round-select-input-probe.json` — isolated controller-input probes from
   a reset title-screen baseline. It captures the baseline and the result of
   Up, Down, Left, Right, Button 1, Button 2 and Start. It is exploratory;
   it contains no gameplay assertions.

The Gearsystem MCP Lab stages the ROM once, then executes every path in
`scenario_profiles[]` sequentially. Each scenario writes its own evidence
under `ci-artifacts/gearsystem-scenario/<scenario-id>/` and is included in
the run artifact `gearsystem-mcp-<run_id>-<attempt>`.

## Evidence interpretation

- A successful workflow/job means the registered scenario runner completed.
- `execution_completed` means the scripted steps ran; it does not mean the
  game behavior was validated.
- `gameplay_validation=not_evaluated` and an empty assertions list are
  expected until explicit predicates are authored.
- The two scenario directories and their separate `report.json` files must
  both be present before claiming that multi-scenario staging/dispatch works.
- Inspect all eight Round Select captures before promoting any controller
  semantics to a verified behavior contract.

The ROM is fetched from the private `sms-roms` Release, hash-checked, staged
in the ephemeral runner and deleted after execution. Never commit or upload
the original ROM.

Before launching Gearsystem scenarios, the Penguin Land workflow now runs the
hash-pinned initial VDP extractor against the staged ROM and checks the
generated manifest against `assets/initial_vdp_extraction_manifest.json`.
The Actions artifact retains the JSON report only; no ROM or extracted binary
asset is uploaded. This is a static asset-provenance gate, not a gameplay
assertion.

The pinned extraction manifest includes five physically resolved 32-byte
CRAM upload tables and one explicitly unresolved source at CPU address 45E2h.
The latter is in the banked 4000h–7FFFh window; until its active mapper bank
is traced, its physical ROM offset must remain null.
