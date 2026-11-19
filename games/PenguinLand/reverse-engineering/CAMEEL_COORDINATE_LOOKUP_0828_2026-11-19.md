# Penguin Land — coordinate helper lookup at 0828h (2026-11-19)

## Provenance

- ROM: Penguin Land (USA/Europe), 131,072 bytes.
- ROM SHA-256: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- Dynamic evidence: existing Gearsystem run #15, artifact ID `14476771681`, ZIP SHA-256 `bc0e2f5a3f8b55f7056246103862679706787a5a094f7033e0f9b4084c94a473`.
- No new emulator execution or GitHub Actions run was performed.

## Lookup semantics

The full coordinate helper at `07CBh` executes:

```asm
07CB  LD   E,(IY+00h)
07CE  LD   D,00h
07D0  LD   HL,0828h
07D3  ADD  HL,DE
...
07DE  LD   A,(HL)          ; subtype-dependent offset
...
07E3  ADD  A,B             ; X plus signed offset
```

The ROM bytes at `0828h` begin:

```
0828: 03 32 FF FF 3A 60 C4 ...
```

The first three lookup entries are therefore:

| `(IY+0)` | ROM byte at `0828h + index` | Signed interpretation |
|---:|---:|---:|
| 0 | `03h` | +3 |
| 1 | `32h` | +50 |
| 2 | `FFh` | −1 |

The following `FFh` at index 3 appears to be a sentinel/padding byte; the code at `082Ch` begins with `LD A,(C460h)`. Do not infer that all 256 values of `(IY+0)` are valid table entries.

The sign selection is exact:
- `A=(IY+10h)`; `RLA` moves its sign bit into carry.
- If carry is set (negative signed high byte), the helper keeps the table offset positive.
- If carry is clear, it executes `NEG`, making the offset negative.
- It then adds that signed offset to X=(IY+8).

This is a direction-dependent X reference point. Its precise gameplay label (leading edge, trailing edge, or another collision anchor) is not established by this calculation alone.

The helper's other coordinate is `Y-13`, clamped through `0744h`. It stores the two clamped results in `C281h/C282h`, ORs them, and returns. Callers apply `AND E0h`, which is nonzero if at least one result lies in the unsigned interval `20h..BFh`.

## Dynamic cross-check from existing run #15

The archived run #15 full actor-pool snapshots read 1,536 bytes from `C400h` through `C9FFh`, with 64-byte actor records. In the baseline sample, active records included:

| Record | `+0` | `+1` state | `+6` Y | `+8` X | Lookup byte |
|---|---:|---:|---:|---:|---:|
| `C400h` | 0 | `02h` | `50h` | `88h` | `03h` (+3) |
| `C440h` | 1 | `12h` | `50h` | `B8h` | `32h` (+50) |
| `C480h` | 2 | `20h` | `80h` | `B8h` | `FFh` (−1) |

The three subtype/index values 0, 1 and 2 are observed in the actor pool and match the first three bytes at the lookup base exactly. This independently supports interpreting `(IY+0)` as an actor-class/subtype index for this helper. The formal field name remains unknown.

Run #15 archive SHA-256 was recomputed locally and matched the recorded digest. The ROM SHA-256 was independently recomputed and matched the expected digest. No new runtime claims are made beyond the already archived snapshots.

## Combined helper model

| Entry | Inputs | Scratch outputs | Additional return effect | Caller predicate |
|---|---|---|---|---|
| `07A6h` | B=X, C=Y | both `C281/C282=clamp(Y)` | B becomes X+5 | `(OR & E0h)`: Y in `20h..BFh` |
| `07CBh` | actor subtype, X, Y, signed horizontal velocity | `C281=clamp(X ± subtype_offset)`; `C282=clamp(Y−13)` | A=OR of both | `(OR & E0h)`: at least one clamped coordinate in `20h..BFh` |
| `07E5h` | C=Y (interior entry into 07CB tail) | `C281=clamp(Y−1)`; `C282=clamp(Y−13)` | A=OR of both | `(OR & E0h)`: Y in `21h..CCh` |

These helpers reuse the same scratch addresses with different meanings. Any future disassembly notes or MSX2 reimplementation must model the call-site-specific data flow, not assign permanent X/Y semantics to `C281h/C282h`.

## Confidence and remaining work

- **High:** first three table bytes; arithmetic and sign behavior; run #15 actor subtype values; consistency between dynamic records and static lookup.
- **Medium:** `(IY+0)` is an actor-class/subtype index; supported by the indexed lookup and observed 0/1/2 records.
- **Open:** semantic label for each offset; whether subtype values above 2 are ever valid at these call sites; exact geometric meaning of the OR predicate; full register liveness of the `07A6h` returned B at `0D44h` and `11D2h`.

## Reproduction

```python
assert rom[0x0828:0x082C] == bytes.fromhex("03 32 FF FF")
assert rom[0x07CB:0x07E5] == bytes.fromhex(
    "FD 5E 00 16 00 21 28 08 19 FD 46 08 FD 4E 06 FD 7E 10 "
    "17 7E 38 02 ED 44 80 47"
)
```
