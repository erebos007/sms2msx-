# GNG-07B — Arthur RGB/opacity corridor candidate, 2026-12-16

Private handoff GNG07B-REPRISE-COMPLETE restored with SHA256SUMS and prepare.sh. Base 504f135a. Build-relevant snapshot, not a proven identical full repository tree. The base build.py, wide.py, import_arthur.py, pose.py, sprites16.asm and fire_inks.asm matched the corresponding Git blobs (wide.py included the previous partial opacity patch). Source-first: original SMS 3D6D pose payload and 3A7B cell descriptors preserve source geometry, order, index 0 transparency and index 1 opacity. Original routine 2A0A / 2A29 controls armor shades, not an original code defect. No gameplay or Z80 changes.

## RGB converter integration

Use owner's sms_to_msx5.py (SHA256 efe0597696c53c3f3d0f5c9ed1e5877520ac3f6d7d15f2f52513a348ce31d430) and arthur_sprites_msx2.zip (SHA256 27cc93fc76490c4d660c32700df21237d7b2789ebc708adb9a21baef6322c39e). They remain private. Existing import_arthur aligns the 82 crops; new adapter uses the non-matte color votes per source index and form, then the supplied RGB333 conversion and perceptual distance against V9938 palettes read back from both GNG07A corridors. Preserve warm skin and beard hues and neutral silver, because unconstrained nearest distance would assign pale skin grey. Opaque contour uses black ink 12. Palette unchanged (including background violet, flash and spells). Use up to three layers per 16-pixel strip and six per scanline for Arthur, as in historical GNG02B budget. These are engineering choices for this shared palette, not a claim of exact SMS color reproduction. 76 non-spell poses in both directions converted; spells and native second directory records byte-identical to GNG07A. Legacy 8x8 fallback still retains its old art when using this adapter.

## Reproduction

From activated DevEnv-v1.1 at source root:
```sh
export GNG_SCROLL_STRIPE=48 GNG_SCROLL_OVERLAP=1 GNG_PRESENT_CAP=5
export GNG_SPRITE_CONVERTER=/private/path/sms_to_msx5.py
python3 games/GhoulsNGhosts/msx2/build.py /private/path/GNG-v1.2.sms --arthur /private/path/arthur_sprites_msx2.zip
python3 games/GhoulsNGhosts/msx2/verify.py
python3 games/GhoulsNGhosts/msx2/spells.py
```
The legacy --arthur path stays unchanged if converter env var is absent. New adapter applies only to first directory non-spells. Run tests/audit_arthur_rgb.py with the original SMS, crop ZIP, converter, GNG07A ROM, historical GNG02B ROM and output directory; its sheet and metrics remain private.

## Executed qualification

- Audit: 152 pose/orientation records, 50,228 original nonzero pixels. Before 9,664 missing opaque pixels and 6,758 violet-index pixels (4/11), after zero missing, zero extra, zero violet indices. All original contour pixels use ink 12. Peak 6 Arthur sprites per scanline; total precomputed entries 1,036 -> 1,471. Exact color fidelity not established, especially subtle tones; some colors necessarily merge.
- Full build PASS, 1 MiB ASCII8 SCREEN 5 SHA256 965eb5aed4687d4f47cdf5c43366513d2152a5fbe34af3049f109326d43edeb5. Last pose bank 125 (<128). Binary diff confined to bank 64 pose directory and pose banks 108–125, native and six spell records unchanged. All other code and data unchanged compared with 07A.
- Real openMSX before/after screenshots in level corridor using five original pose descriptors (0,22,44,64,71) injected at SAT worker entry at tick 30. SAT terminator, patterns and SCT matched ROM records for each. After screenshots show neutral armor, no violet on naked/aged and opaque contour over greenery. This isolates display, not natural transformations. Earlier attempted form-only injections did not exercise the requested naked/aged state (form reverted), so not counted as coverage.
- Natural keyboard verify.py PASS input/motion/pause/sprites/PSG, twice 113 IRQ/2s and 20 extra VBlanks/18s; 07A baseline rerun 115/14. Small but real performance regression; user acceptance and physical test pending. Natural walk probe on shorter route showed identical counter progression. Six spell tests PASS counts 31/31/61/55/94/181 and 3/2/14/1/4/3 SCT states, charge 64, palette restores. No Gearsystem dynamic comparison in this lot.
- An experimental unrolled OUTI transfer yielded 113/20 again; discarded, code and ROM restored to above candidate. No Actions, no merge, no private ROM or assets published.

Next: owner tests colors/opacity, moving over scenery, real scanline competition and cadence. Preserve this candidate for A/B; improve upload/presentation cost with measurement before changing color fidelity. Continue charge/tirs, plants, skeleton, reverse scrolling and later zones; the full game is not qualified.
