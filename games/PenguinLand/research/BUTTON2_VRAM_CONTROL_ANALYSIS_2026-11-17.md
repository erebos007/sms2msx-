# Penguin Land Button 2 — VRAM control analysis (2026-11-17)

## Result

**Button 2 changes the 2×2 tile footprint of the Penguin character in the SMS name table. The observed change is consistent with the digging animation. This experiment does not show terrain removal.**

Confidence: high (0.95) that the captured mutation is the player's tile-based animation; medium-high (0.80) that no terrain mutation occurred in this particular position and time window. Do not generalize to all terrain types or player positions.

## Method

Compared Gearsystem 3.9.25 runs from the same ROM and gameplay-entry sequence:
- `button2-vram-diff-v1`: baseline, Button 2 tap, 30-frame hold, release interval.
- `button2-no-input-vram-control-v1`: same baseline and frame intervals without Button 2.

Both baseline VRAM images are byte-identical (16,384 bytes). Each snapshot reads the full 16 KiB VRAM. VDP R2 is `FFh`; the SMS name-table base is `3800h` (`(R2 & 0Eh) << 10`). The name table contains 32×24 entries of two bytes each.

## Observations

| VRAM address | Name-table cell | Baseline | Button 2 tap | 30-frame hold | Release interval | No-input control |
|---|---:|---:|---:|---:|---:|---:|
| `3A9Ch` | row 10, col 14 | `0421` | `1C61` | `2461` | `3801` | unchanged `0421` |
| `3A9Eh` | row 10, col 15 | `0521` | `1D61` | `2561` | `3901` | unchanged `0521` |
| `3ADCh` | row 11, col 14 | `0621` | `1E61` | `2661` | `3A01` | unchanged `0621` |
| `3ADEh` | row 11, col 15 | `0721` | `1F61` | `2761` | `3B01` | unchanged `0721` |

The four entries form a contiguous 2×2 tile footprint at the player's position. Pattern indices advance across tap/hold/release. Screenshots show the character changing pose while surrounding terrain blocks remain visually unchanged.

## Interpretation and limits

- Confirmed: Button 2 changes the player's 2×2 name-table footprint.
- Strong inference: the observed mutation is the digging animation, not a terrain tile update.
- Not established: whether Button 2 removes a terrain block when aligned with a diggable tile. This position may not be a valid digging setup.

Next test: move Penguin adjacent to a known diggable terrain tile, establish a baseline, press Button 2, capture name-table and pattern-table regions at short intervals, and verify a map-cell change outside the player's footprint. Include a matched no-input control.

Reproduction: Gearsystem run [44041770495](https://github.com/erebos007/sms2msx-/actions/runs/44041770495), artifact `gearsystem-mcp-44041770495-1`. Automated analyzer: `tools/analyze_gearsystem_vram_diff.py`.
