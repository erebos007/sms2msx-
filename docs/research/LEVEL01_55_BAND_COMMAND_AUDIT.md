# Level 1 — 55-Band HMMM Command-Plan Audit

Date: 2026-11-13  
Inputs: checkpoint v15, `level01_hmmm_commands_55bands_v1.bin`, atlas and compact tilemap  
Target geometry: SCREEN 5, 256 dots × 212 visible lines, 128 bytes/line

## Results

Two independent offline checks were performed against the archived command plan.

1. **Command-record structural audit: PASS**
   - Input size: 52,800 bytes = 55 bands × 64 commands × 15 bytes.
   - Every record uses HMMM (R#46 = D0h).
   - Every record copies 8×8 dots.
   - Every source coordinate lies inside the 16×6 atlas region at logical Y=256..303.
   - For each band, the 64 destination rectangles cover exactly 2,048 bytes (256×16 pixels at 4bpp), with no missing or duplicate destination bytes.
   - Destination physical slot is `band_index & 15`, as expected for a 16-band ring.

2. **Software ring-buffer reference simulation: PASS**
   - Initial preload: world bands 0..15 (16 bands / 256 pixels).
   - At scroll step `n >= 1`, load world band `15+n` into physical slot `(15+n) & 15`.
   - 41 scroll positions, from 0 through 640 pixels in 16-pixel increments, were compared against a direct full-map renderer.
   - All 41 views were byte-identical.
   - This is a software reference-model result, not an execution of all 55 bands on the V9938 or in openMSX.

## Reproducible measurements

Command-plan SHA-256:

`210a213b68477c8d879f43aee563edec4c3b35995a6015ef275fb81964e6cc44`

The reference model is the archived `plan/hmmm_ring_reference_sim_v2.py`. It consumes:
- `assets/level01_patterns_v9938_packed_90.bin`
- `assets/level01_tilemap_v9938_compact.bin`

The command audit decodes the 15-byte R#32..R#46 records and checks HMMM geometry, source bounds, and exact destination coverage for all 55 bands.

## Metadata discrepancy found

The archived `level01_hmmm_command_plan_manifest_v1.json` says:
- initial preload: bands 0..14;
- update rule: load band `14+n` at scroll step `n>0`.

That conflicts with the executable reference model `hmmm_ring_reference_sim_v2.py`, which preloads bands 0..15 and loads band `15+n`. The latter is internally consistent with a 256-pixel ring and 16-pixel scroll steps:

- At scroll 0, preload 16 bands to fill the 256-pixel ring.
- At scroll 16, world band 0 has left the ring's leading edge; world band 16 replaces it in physical slot 0.
- More generally, at step n, world band `15+n` is loaded into slot `(15+n) & 15`.

The manifest's preload/update fields are therefore stale or incorrect. Do not use them as runtime scheduling guidance. The simulation logic and this derivation support the corrected rule, but a runtime VDP test is still required.

## Scope and next work

This audit validates the command table's geometry and the software ring model only. It does **not** establish:
- execution timing for 64 HMMM commands;
- safe commands-per-frame scheduling;
- command completion/polling cost;
- ring-buffer behavior during actual VDP scrolling;
- correctness of sprite composition or game runtime.

Next: build an openMSX ROM that executes the 55-band stream (or a representative sequence with repeated slot wrap), captures VRAM readback, and measures command execution and CPU wait time. Only then decide whether the eight-commands-per-frame proposal is viable.
