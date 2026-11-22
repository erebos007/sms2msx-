# H30 — Natural Chimera 1686 collision: actor C5C0, not terrain class40

Agent B | 2026-11-22 | Issues #3/#4 | Original SMS/Gearsystem **no-injection replay** plus isolated actor counterfactual.

## Input provenance and media caveat

- User-provided `Penguin Land (USA, Europe)_COLISION_PENGUIN.chimeraProject`: ZIP of project.json/input.input, **2094 input frames**, SHA-256 `12ff47df483b25f6b949deddc66f201b0024f5f33dea9c643275c4eb435391b2`.
- Original ROM `Penguin Land (USA, Europe).sms`, 131072 bytes, SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- User MP4 named COLISION_PENGUIN: only **one 256×192 completely black image**, 0.016688s, not a usable video record. Image evidence here is original Gearsystem `get_screenshot`, not the defective MP4.
- Original movie key transitions were played 0..1800 using Gearsystem 3.9.25 headless MCP. At movie frame 1669 Right pressed, at 1680 released; **no input is held at collision frames 1686–1687**. No ROM/VRAM/RAM intervention in the original witness.

## Original authentic collision trace

| Boundary frame | Player actor C400 state | X/Y in pixels | Scroll C15B |
|---|---|---|---|
| 1685 | 02h | 116.0625,128 | 20h |
| **1686** | **0Ah** | 116.375,128 | 20h |
| **1687** | **0Bh** | 116.375,128 | 20h |
| 1688 | 0Bh | 116.375,128 | 20h |

The original **terrain class40** at source macro (9,9), screen region X144..159/Y144..159, remains unchanged throughout these frames: VRAM `3CA4=4108h`, `3CA6=4109h`, `3CE4=410Ah`, `3CE6=410Bh`; C29C/C29D/C292 remain zero. The natural scene includes class70 words in screen name columns14/15 row14/15, near the player's position, but **their presence is not evidence of causing the state change**.

## Source Z80 execution breakpoint: definitive writer

From saved original game state at 1685 (private `collision_1685.gs`, 202125? actual file size must be checked separately; do not publish checkpoint) set a **write breakpoint on C401** in rom_ram. Next emulated frame stops just after a write, Z80 `PC=2FAFh`, `IX=C400h` (player), `IY=C5C0h` (active other actor); C401 became **0Ah**.

Source fixed-bank bytes at `2FA3h–2FAFh`:
```asm
2FA3   DD 21 00 C4    LD IX,C400h
2FA7   CD 8C 0B       CALL 0B8Ch  ; actor overlap test
2FAA   D0             RET NC       ; no overlap
2FAB   DD 36 01 0A    LD (IX+1),0Ah
2FAF   C9             RET
```

Separate replay stopped at PC2FA7 *before* `CALL 0B8Ch`: C177=00h, IX=C400h, IY=C5C0h; `debug_step_over` advanced to `2FAAh` with **carry flag set** (AF=74BBh), so `RET NC` was not taken, and player state0Ah was written. This is a direct original-code **actor/actor overlap** trigger, not a terrain-class40 Button2 gate or PC0F57h interaction.

Actor record `C5C0h` at frame1685 has state **33h**, position **X=7800h (120px), Y=7200h (114px)**. By the actual collision call its Y has increased to 7400h (116px). Sprite appearance in Gearsystem screenshot shows an **orange/brown moving rock-like object directly above the penguin**, consistent with the actor-based collision (exact narrative object designation not source-confirmed).

## Controlled counterfactual, same original 1685 save

1. **Unmodified continuation:** `load_state_file` at 1685, `debug_step_frame(1,sync)` → player **02h→0Ah**. The actor C5C1 remains 33h.
2. **Controlled continuation:** reload identical 1685 checkpoint, edit **only RAM C5C1=00h** (disable moving actor state) before stepping the same single frame. Player **remains 02h**.
3. Both runs have identical player final X=7460h and original ROM/VRAM unchanged; no simulated contact injected. Hence the moving actor C5C0 is a **necessary trigger for this specific collision**. The counterfactual is explicitly instrumented; the preceding collision itself was natural.

This counterfactual does **not** establish that class70 always has no effect, nor does it infer any universal solid/non-solid flag. It proves that this frame's 02→0A collision is due to the active sprite/actor C5C0.

## Evidence

- Input-only Gearsystem dynamic captures `collision_trace.json` SHA-256 `92629471c4dcde265745f4b3dce5f4f83e28f38dbe44dc5db3a07e97247cbca2`.
- Controlling two-variant JSON `counterfactual_actor_1686.json` SHA-256 `5fd5799432daee434ea7cf86c0e17374f9135aba75038cdbe93dcbc39b25e2af`.
- Private replay state `collision_1685.gs` SHA-256 `23b0cf0ecd5479c2bb899ff0594aa22f092be7f6383698e2a7fbfeeb07f7c17c`, **not distributed**.
- Original Gearsystem screenshot at 1686 and enlarged crop (local only, user-facing artifacts may link).
- Local SHA/opcode gated `tools/re/penguinland/verify_h30_natural_actor_collision.py` uses original ROM, movie, two traces and confirms original PC2FAF, state 02→0A→0B and controlled necessary actor. Checker run against local inputs; **PASS**.

## Coordination

**Agent A:** This is an authentic naturally encountered moving-actor collision and defeat/damage-state transition 02→0A→0B. Add it to the future actor collision regression matrix if implementing enemy interactions. Do **not** misfile this as proof of class40 terrain Button2 or 0F57 actor state23/24/25. Actor collision guard `0B8Ch` is a separate mechanism from H24 Button2 class query.

**Remaining P1:** actual no-injection `PC=0F57h` class40, `0F8Eh` class80, `0F6Dh` classA0 contacts; original packed map targets and H27 descent route remain valid. H28 P0 egg counterfactual already complete.

Confidence VERY HIGH for original CPU writer, actor class state, and same-checkpoint discriminating intervention. No Github Actions, ROM or savestate publication, merge, or Agent A runtime edits.
