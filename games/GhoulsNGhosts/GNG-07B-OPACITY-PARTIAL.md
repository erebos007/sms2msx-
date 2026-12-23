# GNG-07B — P0 opacity, partial candidate (2026-12-16)

Base 1c3b1cc7223c25ccff006abf3e232c6355c8de5f. The private handoff was found in the library but raw materialization was denied; PROMPT-SUCCESSEUR.md, README-REPRISE.md, prepare.sh, sms_to_msx5.py, private source ROM and images could not be opened. Direct Git HTTPS also failed DNS. Only DevEnv-v1.1.zip was mounted. GNG-07B-HANDOFF.md was read at the pinned branch.

## Source defect and fix

pose.py deliberately drops source contour index 1. wide.player_record previously composed ordinary corridor sprites from that lossy result, so opaque SMS pixels can become holes. GNG07A special forms mapped contour 1 to 14. bitmap.asm sprite_inks explicitly programs palette index 12 as RGB black; it is a nonzero, opaque sprite ink. For the first directory, poses 0..74 only, derive coverage from the original planar SMS pixels (0 transparent), restore contour 1 to ink 12 and use ink 12 if quantization dropped an otherwise opaque pixel. Preserve other existing inks, priority/order, two-layer limit, native second directory and six spell paths. This is a conservative coverage fix, not a new color conversion. Under more than two distinct colors on a row the existing reduction still merges colors. SAT overflow, actual CRAM, and later-zone palettes remain unqualified. The reported ghost effect is not yet reproduced on the real game.

## Executed host test

Local wide.py before edit Git blob bf1cb95cabc5765c4402f754fa6c2e55a8595ed6 matched GitHub. Run tests/test_arthur_opacity.py with the actual wide.py; unrelated unavailable graphics/atlas imports stubbed, levels.word and offset reproduced from the pinned source. Synthetic one-cell descriptor exercises normal/armored/special pose IDs 0,63,64,69,70,71,74 in both directions; also missing quantized fill and native indices. Before: 14 failing subtests plus one empty-record error. After: 3 unittest methods PASS (14 pose/orientation cases plus 2 additional tests). Actual game source ROM, converter, full build and emulator tests unavailable for this checkpoint. No ROM delivered and no release qualification. No gameplay or Z80 changes.

Local SHA256 wide.py 24e58d38e4e2b6a26cb80b85e5ba32c7fc140d60a51ab363d93c5e55428b1a22; test 95b02ea7c445ff2516d0e493de3a99d147ded2dd7c2957cb4f8d9a417016a964. Next acceptance requires the private archive, actual converter integration, pixel comparisons against active palettes, a complete build and real corridor replays. No Actions.

## Follow-up — openMSX V9938 execution

After the host checkpoint, the available DevEnv-v1.1 was unpacked and activated. Original sprites16.asm, fire_inks.asm, native_slot.asm and sprite_ink_live.inc were reconstructed byte-for-byte against their Git blob SHAs. Real z88dk-z80asm and openMSX C-BIOS_MSX2 executed the actual SAT worker with a synthetic SMS planar cell, SCREEN 5 page 2 filled with red. Both before and after used the same worker, 504/512 bytes, ink dispatcher 194/256 bytes. No gameplay ROM was available.

Observed on 16 rows of the raw 320x240 screenshot (X64..71, Y89..104), with R=red backdrop, K=opaque black, G=green fill, W=white:
- Before: WRRGGGRR (three missing opaque contour pixels per row and one false white pixel).
- After: RKKGGGRK (matches source opacity exactly).

SAT/SCT/pattern bytes and actual VDP registers/readback were checked. The committed test_arthur_opacity_vdp.py repeats the corrected case and asserts all 128 screen pixels; local PASS. As with the host test, unrelated missing Python graphics/atlas imports were stubbed; actual wide.py, actual Z80 assembly and actual emulator were used. Synthetic ROM SHA256 before 48f74d7d2cf8671ff127e9d23d12f5ab2dbc237df8a0ceb3f7241ce365693ee4, after 8f405445a0a51b36dd75f132d32d21ccae719296c5adbd844441d406426d1721. Screenshots SHA256 before d9cfd6bebdfa1042f21586ba85a7053cca0670082dfdcd3f2f981447fc86afd0, after 506695b2bd4eba042018b7623cdae42534e4df0a528480fbcf253b2d806cf53e. Nonfatal ALSA warnings. Initial screenshots with throttle off were blank; forcing rendered frames before capture resolved the fixture issue. This confirms one coverage mechanism, not the user's full gameplay regression, palette quality or real-game performance. No game ROM, no release, no Actions.
