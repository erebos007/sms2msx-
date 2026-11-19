# Penguin Land — C15A/C15D scroll-flag lifecycle (2026-11-19)

## Provenance

- ROM: Penguin Land (USA/Europe), 131,072 bytes.
- SHA-256: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- Method: exact byte inspection and scan of absolute/relative branch references in the mounted ROM.
- Existing dynamic confirmation: Gearsystem run #24 artifact `14478543883`, already documented in `CAMEEL_STARTUP_TIMER_GATE_RUN24_2026-11-19.md`.
- No new emulator/Actions run.

## Writer inventory

Exact `LD (C15A),A` stores occur at seven addresses:

| Address | Effect | Context |
|---|---|---|
| `0163h` | set `C15A=1`, then `C15D=2` | transition gate `0131h` after C144/C110/scroll-idle/C17C/queue tests |
| `16ACh` | set `C15A=1`, `C298=1` | C440 state-13 collision branch |
| `1711h` | set `C15A=1`, `C298=0` | C440 state-13 alternate transition branch |
| `2021h` | set `C15A=1`; startup also sets `C15D=1` | level initialization |
| `216Bh` | clear `C15A`, `C15D`, `C167`, `C168` | isolated cleanup block after unconditional JP in dispatcher |
| `21A0h` | clear `C15A`, `C15B`, `C15D` | active tail of scroll-window initializer `2178h` |
| `2310h` | clear `C15A`, `C15D` | normal camera-follow stop path |

This corrects the earlier writer inventory: `21A0h` was omitted from the previous direct-reference list.

## Active clear paths

### Scroll-window initialization: 2178h → 21A0h

The dispatcher at `215Ch` selects `2178h` when `C15D=1`. The initializer configures the VDP and loads the initial 13 map bands. Its active tail is:

```asm
219F  XOR  A
21A0  LD   (C15Ah),A
21A3  LD   (C15Bh),A
21A6  LD   (C15Dh),A
21A9  RET
```

Thus startup's `C15A=1/C15D=1` is cleared only after the scroll-window initialization work completes. Run #24's frame-15 clear and frame-16 first timer decrement are consistent with this tail; the artifact did not capture the PC, so the exact executing instruction at that frame remains statically inferred rather than directly traced.

The same path is used when the Down-controlled scroll mode reaches its terminal band count: `2276h` sets `C15D=1` and restores the saved band index; it does not clear `C15A`. The next dispatcher visit therefore selects `2178h`, whose tail clears the scroll flags. This is a two-stage completion, not an immediate clear at `2276h`.

### Camera-follow stop: 22B9h → 230Fh

At `22B9h`, the camera-follow path reads `C446h), the integer Y byte of actor `C440h`. If `C446h < 51h`, it branches to `230Fh):

```asm
230F  XOR  A
2310  LD   (C15Ah),A
2313  LD   (C15Dh),A
2316  RET
```

This ends that camera-scroll episode immediately. The `C15B` scroll accumulator is not cleared on this path.

## The 216Bh cleanup block

Bytes at `216Ah` form another clear sequence:

```asm
216A  XOR  A
216B  LD   (C15Ah),A
216E  LD   (C15Dh),A
2171  LD   (C167h),A
2174  LD   (C168h),A
2177  RET
```

However, the dispatcher immediately before it ends with an unconditional `JP 21AAh` at `2167h`. A scan of the ROM found no absolute CALL/JP or relative JR/DJNZ target to `216Ah`. This makes the block apparently orphaned/unreachable from the statically identified paths. Computed control flow is not exhaustively ruled out, so classify it as **probably dead legacy cleanup**, not definitively unreachable. Do not treat `216Bh` as the active scroll-window initializer clear; that is `21A0h`.

## Reconstructed lifecycle

```text
Startup:
  2021: C15A=1, C15D=1
    -> 026A diverts to 214F
    -> 215C selects 2178
    -> 2178 loads initial scroll window
    -> 21A0 clears C15A/C15B/C15D
    -> ordinary gameplay resumes on next main-loop iteration

Down-controlled transition:
  0131: C15A=1, C15D=2
    -> 21AA / 2237 streams bands while Down is held
    -> 2276 sets C15D=1 (C15A remains set)
    -> next dispatcher selects 2178
    -> 21A0 clears flags

Camera-follow episode:
  16AC or 1711 sets C15A=1
    -> 22B9 camera-follow path while C15D=0
    -> when C446<51h, 230F clears C15A/C15D
```

The last branch is the static lifecycle implied by the writer and reader paths; the exact circumstances that lead the actor state machine to 16AC/1711 remain a separate question.

## Confidence and limits

- **High:** seven direct C15A store locations; active initializer clear at 21A0; camera stop clear at 2310; two-stage Down-scroll completion through 2276→2178→21A0.
- **Medium-high:** run #24 startup clear corresponds to completion of the 2178 initializer. Dynamic RAM snapshots confirm the flag transition, but no PC trace identifies the exact store instruction.
- **Medium:** 216A cleanup is orphaned legacy code. No absolute or relative branch target was found, but indirect/computed control flow has not been exhaustively proven absent.
- **Open:** full state-13 conditions leading to 16AC/1711; whether any computed path reaches 216A; precise C15D transitions for every actor-driven camera-scroll episode.

## Reproduction signatures

```python
assert rom[0x219E:0x21A9] == bytes.fromhex(
    "AF 32 5A C1 32 5B C1 32 5D C1 C9"
)
assert rom[0x230F:0x2317] == bytes.fromhex(
    "AF 32 5A C1 32 5D C1 C9"
)
assert rom[0x216A:0x2178] == bytes.fromhex(
    "AF 32 5A C1 32 5D C1 32 67 C1 32 68 C1 C9"
)
assert rom[0x2167:0x216A] == bytes.fromhex("C3 AA 21")
```
