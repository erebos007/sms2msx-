# H22 — Natural Chimera START01 3020-frame replay: Button 2 class20 actual PC=0F42h

2026-11-21 | Agent B | Issues #3/#4 | **Unmodified original-SMS gameplay replay**; reviewer/integrator: Agent C.

## Inputs, provenance, reproducibility

- User-provided original `Penguin Land (USA, Europe).sms`, 131072 bytes, SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- User-provided **new** `Penguin Land (USA, Europe)_START01.chimeraProject`, ZIP Chimera TAS with exactly **3020 input rows 0..3019**; SHA-256 `ccfc9f63a3fb85e156c19f01dd16f224dd2b9c8dd295bb5e8d0e41c99b617ac2`. This is **not** the historical START01 1497-frame movie used in H16.
- User-supplied MP4s `START01.mp4` (1854 frames), `MoveEGG01.mp4` (1165 frames) jointly cover approximately the recorded movie with a one-image alignment ambiguity. They provided visual context; this report's actual memory/state evidence comes from replaying Chimera button transitions.
- Gearsystem 3.9.25 original-ROM MCP, user-provided SDL3/sndio libraries extracted into a local directory, no code or RAM/VDP patches and no GitHub Actions.
- Emulated the full 3020-frame sequence with `controller_macro` and `controller_button` transitions. Note the event at **movie input frame 2808** is applied at the 2808 frame boundary; resulting state is read at boundary **2809**. Input `Button2` held across frames 2808..2838 and released at 2839.

## First natural class20 contact, actor-state transition

| Frame boundary | Player state (C401) | Player fixed X,Y (8.8) | Egg state C441 | C114 edge | C29C / C29D |
|---:|---|---|---:|---:|---:|
| 2808 pre-press | 02h | 7A40h,5000h (X=122.25,Y=80) | 12h | 00 | 00 / 00 |
| **2809** first frame | **04h** | 7800h,5000h (X=120,Y=80) | 12h | **20h** | 00 / 00 |
| 2839 release | 04h | 7800h,5000h | 12h | 00 | 00 / 00 |
| **2900** follow-up | **02h** | 7800h,3000h (X=120,Y=48) | 12h | 00 | 00 / 00 |

**Separate replay with execution breakpoints** `0F42,0F57,0F6C,0F6D,0F8E` installed immediately before the same movie frame2808 input: the original Z80 stopped at **PC=0F42h, A=20h, BC=3A98h, IY=C400h, C114=20h**. Gearsystem reports the one-frame sync step as interrupted before completion because the breakpoint fired (`frames_executed=0`), which is **expected**, not a crash. The unbroken replay independently confirms subsequent state02→04 and eventual return02. Original ROM execution confirms H10's corrected 20h dispatch and a real playable contact.

## What this replay does and does not show

- At 2808/2809 the 896 visible SMS name-table entries contain no class80,90,A0,B0,C0. Class counts are 20:336, 00:532, 60:16, 70:4, E0:4, 40:4.
- At 2820 the distribution is 20:332 and 60:20; there are **four fewer class20 and four more class60 name words**. By 2900 class60 is back to 16, but the entire visible map has also scrolled/changed (class20=364, class00=504). **This is a candidate transient graphic change**, not byte-addressed proof of a class20→60 mutation; without matching VRAM addresses and write-PC traces, do not assign causality.
- C29C/C29D remain zero at every saved 2808–2900 checkpoint, and no 90/B0 name word is detected in the active name table. This **does not invalidate** H18's injected proof of source-code 90/B0 mechanisms: the natural movie only contacts class20 at this point.
- Egg state stays 12h in all target snapshots, but its X moved naturally from X184 at frame1497 to X103.25 at frame2673. Natural movement/context exists, yet no particular egg/terrain collision rule is concluded here.
- The frame boundary includes no artificial actor repositioning. The precise sampling logic for the four class60 name words, and natural routes to the unique original source macrocells (11,36) [80] and (9,36) [A0], remain open.

## Evidence and regression

Private local source captures:
- `movie_3020_macro_replay.json` — SHA-256 `ee3ddf57e4d1ebe619acf9e34392528c14c15f3c853c23110288c6797de1b6c0`.
- `movie_3020_branch_break.json` — SHA-256 `8446b91afff0279011c21a498a559345608b108b629b9648c22ff7ced95ac006`.
- Extracted input event JSON (24 transitions) is included in private trace archive. Input project SHA listed above.
- Private evidence package `Chimera_START01_3020_DYNAMIC_H22_EVIDENCE.zip` SHA-256 `0b040243f47e794a13558d4563bc1c2cc1a580ad5d55eb5c24c340d5d594d8c8`.
- New offline analyzer `tools/re/penguinland/verify_h22_natural_chimera_contact.py` checks ROM/movie SHA tags, 2808 press/2839 release, actor states/positions, actual original CPU PC/A/BC/IY, controller edge, class distribution and zero 90/B0 timers; same checks locally **PASS**.

## Forward plan in priority order

1. Continue **natural**, no-injection Chimera replay investigation: examine other START02/START03 input movies to reach original source class80/A0 or equivalent class locations; maintain separate movie SHA/frame zero and verify visual alignment.
2. Identify the **exact VRAM name-table addresses** of the four class20→60 distribution changes at 2810..2820 with per-frame VDP snapshots, and correlate with original writer/state machine rather than assuming H11 or H06 semantics.
3. Class40 state23/24/25 natural input contact near initial visible source macro (9,9); H19's reversal 40→60→00→40 is valid for injected branch.
4. C0 original egg-contact triggers, E0/C19C and per-actor physical collisions; preserve UNKNOWN until unmodified replay VRAM/CPU witness.

Confidence HIGH for real class20 branch execution and state/edge snapshots; MEDIUM for inferred class distribution transition; UNKNOWN for actual writer and naturally reached 90/B0/C0. No MSX2 runtime edits, no ROM upload, no GitHub Actions, no merges by B.
