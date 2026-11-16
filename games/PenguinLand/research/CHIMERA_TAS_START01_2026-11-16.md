# Chimera TAS capture — Penguin Land START01 (2026-11-16)

## Scope

First user-supplied Chimera TAS project and companion MP4 for the Penguin Land (USA, Europe) Master System ROM. Purpose: validate the capture workflow and establish a frame-indexed startup reference. This is an exploratory capture, not yet a CI regression.

## Artifacts and integrity

| Artifact | Size | SHA-256 |
|---|---:|---|
| `penguin-land-usa-europe_START01.chimeraProject` | 1,832 bytes | `b8b3853efa04e4a172cb6e17f3fd62f1f54d79df53df31c79715f6d98d23ab92` |
| `Penguin Land (USA, Europe).mp4` | 604,632 bytes | `56897e502b18d36302cd064b3b3ef58c2841ccd7beefcf81b97edaf725b4a087` |

The Chimera project is a ZIP container with `project.json` and `input.input`. The ROM binary is not embedded; the project refers to `penguin-land-usa-europe.sms`.

## Project metadata

- Chimera project ID: `0eb9b179f4dbf663`
- Project title: `penguin-land-usa-europe`
- Core: Gearsystem
- Core version/commit: `fbd5a45f9737955bfceb209f56d8d33408698a18`
- Core SHA-1 field: `C1FEB5574E52DA9BF575CBE461D4F05D9CA78650`
- System: SMS
- BIOS: disabled
- Region/timing/mapper: auto
- ROM slot: `cart_sms`
- ROM filename recorded: `penguin-land-usa-europe.sms`
- ROM SHA-1 recorded by project: `8762239C339A084DFB8443CC38515301476BDE28`
- Rerecord count: 0

The project metadata is the source for the above values. The ROM itself was not supplied as a separate file in this capture.

## Video properties

- Resolution: 256×192
- Frame rate: 59.9227434 fps
- Frame count: 1496
- Duration: approximately 24.9655 s

## Frame-indexed visual observations

These are visual observations from sampled frames, not internal game-state assertions:

| Video frame | Approx. time | Visible state |
|---:|---:|---|
| 0 | 0.000 s | Black |
| 135 | 2.253 s | Penguin Land title/menu; menu options visible |
| 271–815 | 4.52–13.60 s | Title/menu remains visible in sampled checkpoints |
| 951 | 15.87 s | Grey transition/status screen with Penguin and score/egg/round fields |
| 1087 | 18.13 s | Grey status screen; “GAME START” visible |
| 1223 | 20.41 s | First level gameplay visible |
| 1359–1495 | 22.69–24.97 s | Gameplay remains visible |

The sampled video supports that the movie reaches the first level. It does not by itself prove the exact frame on which player control becomes active.

## TAS input stream observations

- `input.input` contains 1497 rows, one more than the MP4 frame count. Investigate Chimera's frame-zero/final-row convention before aligning blindly.
- There are 32 distinct serialized rows and 37 row transitions.
- Three short pulses are visible in the same player-1 button field:
  - frames 686–697: 12 frames
  - frames 809–820: 12 frames
  - frames 1165–1172: 8 frames
- The compact six-character button mask appears as `....1.` during these pulses.
- Do **not** yet label this field Button 1 or Button 2. Confirm the input column ordering and bit-to-control mapping against Chimera's Gearsystem core declaration / exported movie semantics first.
- Other varying numeric fields near the start/end appear to be analog/pointer-related data; their meaning has not been established and should not be interpreted as player movement without checking the core's input schema.

## Interpretation and confidence

- **High confidence:** project and MP4 are valid readable artifacts; video is ~25 s and shows title/menu, transition/status screen and first-level gameplay.
- **High confidence:** project uses Gearsystem, SMS, and no boot BIOS.
- **High confidence:** three pulses occur in one serialized P1 button field at the frame ranges above.
- **Not yet established:** semantic identity of that button field; exact menu transition frame; exact gameplay-control handoff frame; whether the first 1497th input row is frame 1496 or a terminal/current-frame record.

## Next technical actions

1. Inspect Gearsystem core input declarations and Chimera movie format to decode `....1.` and establish the input row/frame convention.
2. Build a converter from Chimera `.input` movie data to SMS2MSX scenario JSON, preserving exact per-frame inputs and source metadata.
3. Replay the startup scenario in the canonical Gearsystem GitHub Actions MCP lab and capture checkpoints around title → round select → transition → gameplay.
4. Follow with isolated short movies: movement/jump; digging; egg motion/collision; enemy interaction; level completion.
5. Retain project/movie and MP4 together. Movie is authoritative for frame inputs; MP4 is visual corroboration.
