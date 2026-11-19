# Penguin Land — DD01h write-watchpoint and FE-gate gameplay observation

Date: 2026-11-19  
ROM: Penguin Land (USA, Europe).sms — 131072 bytes  
ROM SHA-256: 4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310  
Runtime: Gearsystem 3.9.25, Linux x86-64, headless MCP  
Repository baseline: b7011565325ed593dc673002fb3445c29f9b31fd (uploaded ZIP); analysis documentation subsequently committed to main.

## Objective

Determine whether DD01h is written during normal Round 01 gameplay and whether the special FE dispatcher gate at 569Ah is reached by ordinary controls or the first 15-second idle interval.

## Reproduction protocol

1. Load the unmodified ROM.
2. Boot for 180 frames.
3. Tap controller 1; wait 90 frames.
4. Tap controller 1; wait 3 frames.
5. Wait 360 frames through the level presentation.
6. Tap controller 1; wait 29 frames to active gameplay.
7. Confirm active-gameplay screen and read RAM area 7 at offset 1D00h.
8. Install a write watchpoint at logical address DD01h (memory_area=rom_ram, write=true) and an execute breakpoint at 569Ah.
9. Run 900 frames with no input.
10. In a separate repeat of the same deterministic startup, test each of right, left, up, down, 1, 2: hold 60 frames, release, wait 60 frames. Keep both breakpoints installed.

RAM area 7 is the 16 KiB CPU RAM window C000h–FFFFh. Therefore DD00h is at physical offset 1D00h. Earlier ad-hoc reads at offset 1A00h addressed DA00h, not DD00h; do not reuse that offset.

## Results

### Initial active-gameplay global block

Read at RAM area 7, offset 1D00h:

`01 00 80 00 ...`

| Address | Value | Meaning established here |
|---|---:|---|
| DD00h | 01h | DD00!=0 service family |
| DD01h | 00h | FE-selector gate disabled |
| DD02h | 80h | current selector/state byte |
| DD03h | 00h | unchanged |

The screen capture showed active Round 01 gameplay, not the title/menu.

### BIOS false positive excluded

A first exploratory watchpoint installed before boot stopped at PC=007Ah during BIOS RAM initialization. This is the expected bulk RAM-clear path, not a game-level DD01h writer. All subsequent observations installed the watchpoint only after active gameplay began.

### 900-frame idle window

- debug_step_frame: 900/900 frames completed.
- DD01h write watchpoint: not hit.
- FE gate execution breakpoint 569Ah: not hit.
- DD00..DD03 remained 01 00 80 00 in the subsequent captured block.

### Controlled input sweep

Six input windows, each 60 frames pressed + 60 frames released:
- Right
- Left
- Up
- Down
- Button 1
- Button 2

No DD01h write breakpoint or FE-gate execution breakpoint was hit in the completed windows. The test therefore excludes only these inputs and this observation interval; it does not exclude round transitions, level completion, egg-loss/respawn, alternate modes or other script paths.

### F8h/F9h handler observation

With execution breakpoints at 5818h (F8h call) and 5833h (F9h return), plus 569Ah, a further 900-frame active Round 01 idle window completed without any of the three breakpoints being reached.

This does not invalidate the static handler interpretation. It only shows that these handlers were not reached in that specific idle interval.

## Static pointer-literal scan

The ROM contains the little-endian byte sequence 01 DD at offsets:
- 569Bh: operand of the known LD A,(DD01h);
- 9977h and D977h: embedded in repeated data-like byte sequences beginning 00 F6 01 F8 ...;
- 1D77Fh: embedded in a sequence of compact pointer/record-like values.

No direct absolute store to DD01h was found by the existing verifier. The three non-code occurrences are not yet classified as pointers or data; do not treat them as writers.

## Conclusions

**High confidence**
- The FE-selector gate is zero throughout the tested active Round 01 baseline.
- No write to DD01h occurred during the 900-frame idle window or the six controlled input windows.
- No FE dispatch reached 569Ah in those windows.
- F8h/F9h handlers were not reached during the separate 900-frame idle observation.

**Not established**
- Whether DD01h is written during level transitions, egg-loss/respawn, round completion or alternate modes.
- Whether the data occurrences at 9977h/D977h/1D77Fh are related to DD01h.
- Whether F8h/F9h are reachable in other active streams or later game states.

## Next discriminating test

Use the documented Cameel first-cycle timing to advance through the first egg-loss/respawn transition with DD01h write watchpoint and 569Ah execute breakpoint installed. This is a new transition-focused observation, not another 900-frame idle baseline. Use asynchronous frame stepping only if the MCP client waits for completion before issuing further reads; the previous attempted multi-segment async sequence did not yield a completed, synchronized observation and is excluded from evidence.

No RAM writes, ROM patches or GitHub Actions were used.
