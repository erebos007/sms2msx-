# H31 — User Chimera COLISION40h: visually correct original class40 rock, but no proven terrain interaction

Date: 2026-11-22 | Agent B | Issue #4 | **Natural original SMS replay plus explicitly instrumented negative controls.** This report does NOT claim a natural `PC=0F57h` trigger.

## Input, integrity, media

- Original user-supplied SMS ROM, 131072 bytes, SHA256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- User Chimera `Penguin Land (USA, Europe)_COLISION40h.chimeraProject`: **1855** input rows, SHA256 `54d8e71791316b04942c020cf8257604bd41278468f6f5dede2fc391cb66275c`.
- User corresponding MP4 has **1854 valid H264 images at ~60fps**; SHA256 `94bdeb8e1404e4374dbacffcc7127e0fd4fbe3ed7d4cb8aa8989cc36dd355fa6`. Unlike the previous COLISION_PENGUIN MP4 this one is valid and displays the scene.
- Replayed whole input movie 0..1854 on original SMS Gearsystem 3.9.25 with matching input button events. No ROM/VRAM/RAM interventions in the primary witness.
- There are five Button2 press edges at movie input frames **221,266,480,585,1172**. The **last release is frame1187**. The final rock approach from 1300 onwards has no Button2 edges.

## Original class40 rock positively identified in live SMS VRAM and source map

Initial Level01 source macro **(9,9)** corresponds to visible **screen X144..159,Y144..159** (SMS name rows18–19, columns18–19, C15B=0).
- `3CA4h=4108h`, `3CA6h=4109h`, `3CE4h=410Ah`, `3CE6h=410Bh`.
- The four words appear **unchanged in all captured original-gameplay snapshots 1100–1854**. They match four original source graphics template words and class nibble 40h.
- At frame1300: player C400 state02, X=95E0h=149.875, Y=8000h=128; actor is directly above the rock in the image, but actor's recorded anchor Y=128 is **16px above the rock top Y144**. This is strong visual **identification of the correct class40 object**, not yet a source-code collision proof.
- At frame1400 player state03, X=174.5,Y137.75; at frame1450 state02 X169.1875,Y176, i.e. passes to the right of the rock while descending.
- Throughout 1300–1854, C292/C29C/C29D remain zero in collected checkpoints; the class40 name words stay 4108–410B. No **input** capable of causing `0F57h` appears after 1187. We did **not** capture a `PC=0F57h` breakpoint and must not infer that it executed.
- This file therefore demonstrates **natural proximity to class40 terrain**, not natural Button2 class40 mutation `40→60→00→40` (H19 instrumental only).

## Counterfactual — negative, not proof of absence of physical collision

A private Gearsystem state was saved at natural frame1300; original CPU/actors/VRAM unchanged, player 149.875/128. From this **identical checkpoint** four independent controlled runs were evaluated:
- original VRAM + hold Left30,
- **only** 4 class40 high-byte VDP attributes at 3CA5/3CA7/3CE5/3CE7 changed `41h→01h` (class00) + hold Left30,
- original VRAM + hold Right30,
- same class40 attribute intervention + hold Right30.

Every corresponding **frame-by-frame player X, Y, state** for 30 frames matches exactly between each original vs altered pair. Even 30 frames idle with class40 intact/neutralized yielded identical stationary positions. The VRAM writes were individually acknowledged by emulator and old high byte checked as 41h.

Interpretation: changing these four class attributes from 40 to 00 at frame1300 does **not** change this tested player's immediate motion for 30 frames with neutral, Left or Right controls. **This does not establish non-solidity of class40 in general.** It may mean the actor is not yet querying those cells, other cells/conditions limit movement, or the gameplay physics requires a different approach vector. The test was deliberately controlled and must not be described as a natural gameplay event.

In particular it is **not a valid class40 Button2 interaction acceptance**: `PC0F57`, actor states23/24/25, mutation of 4108–410B and physical contact under the correct geometry are still P1 outstanding.

## Evidence provenance

Private, local source records:
- `collision40_trace.json` SHA256 `014adf5f95fdf1e691882d4410d2adbefa9d361fe852c719805dffa58d8e32ae`: no-injection snapshots through frame1854.
- `collision40_pre1300_trace.json` SHA256 `b053168b0090ff42b97a0cb7829535b6432e668b2fc6024d0e2d5a4891d6d768`: natural snapshots around the approach and checkpoint frame1300.
- `natural_player_path_1300_1500.json` SHA256 `197650fe384be6fd960514d9d79d826c4470dbb49ee6625228f96a8fc6c7d682`: true input-only actor X/Y/state for 201 consecutive frames.
- `class40_support_counterfactual.json` SHA256 `32ddb58dd558fd04ad024ea59b5e65987c01942dbd4c16ce1e5316941dc3647f`: two idle alternatives, same player output.
- `class40_move_counterfactual.json` SHA256 `fd35306e10531edc58bd8f15ee32507b565a619aba55deea9b4d3a22b1a63099`: four directional 30-frame comparisons.
- `frame1300.png` extracted from original user MP4 SHA256 `4603bde591c9ccf8e8b28e997d184000205f21566ff838858ad16ccec9c917b4`.
- Checkpoint `collision40_1300.gs` retained local/private only, no savestate or ROM committed.

## Actionable handoff

- **Agent A:** label this scenario *class40 visually located in gameplay*, **NOT a physically confirmed class40 collision or Button2 0F57 mutation**. Counterfactual negative at actorY128 distinguishes appearance from source collision. Do not change the MSX2 terrain collision map based on the nearby sprite alone.
- **Agent B next:** use the current source rock and controller inputs to bring the player into a truly source-sampled contact and press Button2 **while state02**, or prioritize macro(6,22)/(5,33) whose lateral neighbors are not empty (H27). H24's first-sample nonzero and overhead gate may make this isolated macro(9,9) unsuitable for Button2.
- Report no class40 time counter/animation observed. Earlier H19 controlled 40→60→00→40 remains the code behavior for the instrumented path and must not be relabeled natural.
- No GitHub Actions, no merge, no Agent A runtime changes.

Confidence HIGH on actual source ROM class40 VRAM, Chimera frames and unchanged output in controlled tests; UNKNOWN on whether there is ever a physically effective class40 collision elsewhere in this movie.
