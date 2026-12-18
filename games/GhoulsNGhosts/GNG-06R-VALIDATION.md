# GNG-06R — reconstructed and tested 2026-12-16

Reconstruction, not binary-identical to earlier GNG-06. Six modified source files checked against local Git blob hashes. Build from private SMS v1.2 with GNG_SCROLL_STRIPE=48 GNG_SCROLL_OVERLAP=1 GNG_PRESENT_CAP=5. ROM SHA256 dcea64dc4c8c541b9c02313fbfa2e5d7663dd8d9af57501f105b087629c0076c. ROM not published.

Palette lifecycle at 9F80 independent of 8/16 SAT selection; 504/512 and 194/256 byte routines. Correct padding uses label-relative offset. Guard palette pages below 9F00. Restored adaptive.inc cap override. Tests spells.py check hardware active and 16 SCT rows after first four samples. Pose/update/duration/colour states: 75/31/.484/3, 76/31/.484/2, 77/61/.984/14, 78/55/.886/1, 79/94/1.534/4, 80/181/2.987/3. All PASS; charge 64, return palette 0500, cyan assertion PASS. verify.py PASS input/motion/pause/sprites/PSG; 115 IRQs over 2s; 14 extra VBlanks through 18s. Nonfatal ALSA sequencer warnings.

Limits: starting corridor test, selected SCT patterns only, no exhaustive pixel or overflow proof. Different colour-state counts from previous GNG06. Whole-tree identity to private archive not established. No claim of visual fidelity. Next: SMS live CRAM and MSX palette captures for naked/aged Arthur; charge animations. No ROM or proprietary assets in commit. No merge.
