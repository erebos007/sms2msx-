# GNG-07B — P0 opacity, partial candidate (2026-12-16)

Base 1c3b1cc7223c25ccff006abf3e232c6355c8de5f. The private handoff was found in the library but raw materialization was denied; PROMPT-SUCCESSEUR.md, README-REPRISE.md, prepare.sh, sms_to_msx5.py, private source ROM and images could not be opened. Direct Git HTTPS also failed DNS. Only DevEnv-v1.1.zip was mounted. GNG-07B-HANDOFF.md was read at the pinned branch.

## Source defect and fix

pose.py deliberately drops source contour index 1. wide.player_record previously composed ordinary corridor sprites from that lossy result, so opaque SMS pixels can become holes. GNG07A special forms mapped contour 1 to 14. bitmap.asm sprite_inks explicitly programs palette index 12 as RGB black; it is a nonzero, opaque sprite ink. For the first directory, poses 0..74 only, derive coverage from the original planar SMS pixels (0 transparent), restore contour 1 to ink 12 and use ink 12 if quantization dropped an otherwise opaque pixel. Preserve other existing inks, priority/order, two-layer limit, native second directory and six spell paths. This is a conservative coverage fix, not a new color conversion. Under more than two distinct colors on a row the existing reduction still merges colors. SAT overflow, actual CRAM, and later-zone palettes remain unqualified. The reported ghost effect is not yet reproduced on the real game.

## Executed host test

Local wide.py before edit Git blob bf1cb95cabc5765c4402f754fa6c2e55a8595ed6 matched GitHub. Run tests/test_arthur_opacity.py with the actual wide.py; unrelated unavailable graphics/atlas imports stubbed, levels.word and offset reproduced from the pinned source. Synthetic one-cell descriptor exercises normal/armored/special pose IDs 0,63,64,69,70,71,74 in both directions; also missing quantized fill and native indices. Before: 14 failing subtests plus one empty-record error. After: 3 unittest methods PASS (14 pose/orientation cases plus 2 additional tests). Actual game source ROM, converter, full build and emulator tests unavailable for this checkpoint. No ROM delivered and no release qualification. No gameplay or Z80 changes.

Local SHA256 wide.py 24e58d38e4e2b6a26cb80b85e5ba32c7fc140d60a51ab363d93c5e55428b1a22; test 95b02ea7c445ff2516d0e493de3a99d147ded2dd7c2957cb4f8d9a417016a964. Next acceptance requires the private archive, actual converter integration, pixel comparisons against active palettes, a complete build and real corridor replays. No Actions.
