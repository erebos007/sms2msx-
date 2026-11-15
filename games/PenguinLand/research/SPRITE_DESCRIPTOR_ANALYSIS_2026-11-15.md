# Penguin Land SMS — initial sprite descriptor analysis

Date: 2026-11-15

## Scope and evidence

This is a static decode of the initial frame-0 sprite descriptors in the external original ROM. It is not a Gearsystem runtime capture.

The coordinate mapping is established from the Z80 code. The startup sequence writes VDP register 1 = E0h at 00C4h; bits 1:0 are zero, selecting 8×8 sprites without magnification, so the bounds below use 8×8 hardware sprite dimensions.

The renderer evidence is:
- Renderer 0694h writes one byte per sprite to C300h using actor offset +6.
- It writes X/pattern pairs to C360h using actor offset +8.
- Upload routine 05F3h copies C300h to VDP address 3F00h and C360h to 3F80h. In SMS Mode 4 these are the sprite Y table and the X/pattern table.
- Therefore +6 = Y and +8 = X.

ROM identity: 131,072 bytes, SHA-256 4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310.

## Initial actor origins

| Actor record | Role | Y (+6) | X (+8) | Descriptor base | Frame-0 pointer | Sprite count |
|---|---|---:|---:|---:|---:|---:|
| C400h | Penguin / player | 50h (80) | 88h (136) | 1452h | 1454h | 8 |
| C440h | Egg / objective candidate | 50h (80) | B8h (184) | 1843h | 1845h | 4 |

The actor origins have identical Y and differ by 48 pixels in X. The camera reads C446h, which is the Y coordinate of the C440h record. This is consistent with the camera following the egg as it moves vertically through the level.

## Decoded frame-0 OAM entries

Coordinates below are the values produced by the renderer before the VDP upload. Pattern values are the pattern byte emitted by the renderer's overlapping three-byte descriptor stream.

### Penguin — C400h

| Sprite | X | Y | Pattern |
|---:|---:|---:|---:|
| 0 | 140 | 56 | E8 |
| 1 | 141 | 56 | F0 |
| 2 | 142 | 64 | F0 |
| 3 | 143 | 64 | F0 |
| 4 | 144 | 64 | F8 |
| 5 | 145 | 72 | F8 |
| 6 | 146 | 72 | F8 |
| 7 | 147 | 72 | 1B |

Hardware sprite bounding rectangle (half-open): [140,155) × [56,80) (15×24 pixels).

### Egg candidate — C440h

| Sprite | X | Y | Pattern |
|---:|---:|---:|---:|
| 0 | 196 | 63 | EF |
| 1 | 197 | 63 | F7 |
| 2 | 198 | 71 | F7 |
| 3 | 199 | 71 | 00 |

Hardware sprite bounding rectangle (half-open): [196,207) × [63,79) (11×16 pixels).

## Interpretation

The static sprite layout is consistent with two distinct entities:
- The Penguin is a larger 8-sprite object.
- The second actor is a smaller 4-sprite object, initially 48 pixels to the right of the Penguin's actor origin.
- The second actor has an independent state machine and collision checks against the Penguin.
- The camera follows the second actor's Y coordinate.

Taken together with Penguin Land's push-the-egg objective, C440h is now a high-confidence egg/objective actor identification. This is stronger than the earlier inference based only on actor state and camera behavior.

The sprite pattern IDs have been decoded, but pixel-accurate visual confirmation is still pending. The next definitive check is to load the exact ROM in Gearsystem, inspect the live sprite list/image, and correlate the displayed sprites with these OAM entries. No live SMS execution is claimed here.

## Reproduction

Run:
python3 tools/dump_penguinland_sprite_descriptors.py "/path/to/Penguin Land (USA, Europe).sms" --json build/penguinland_sprite_descriptors.json

The ROM is intentionally not committed.


## C440h alternate sprite states

The C440h state machine also changes its sprite descriptor set in later states:

| State | Code that selects the descriptor | Descriptor base | Frame-0 pointer | Sprite count |
|---:|---:|---:|---:|---:|
| 11h / initial state 12h | 1491h | 1843h | 1845h | 4 |
| 20h | 179Eh | 1858h | 185Ch | 2 |
| 22h | 186Ah | 1AE4h | 1AE6h | 4 |
| 24h | 196Ah | 1AE4h | 1AE6h | 4 |

This is additional evidence that C440h is a multi-state objective object rather than a static decoration. The descriptor changes are facts from the ROM; interpreting the alternate forms as egg movement/impact/breakage stages remains a hypothesis until their graphics and runtime transitions are observed.
