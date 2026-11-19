# Penguin Land — coordinate gate shared helper analysis (2026-11-19)

## Provenance

- ROM: Penguin Land (USA/Europe), 131,072 bytes.
- ROM SHA-256: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- Analysis method: local byte-level inspection of the user-provided ROM; no emulator run and no GitHub Actions run.
- Relevant exact byte signatures were independently checked at `0744h`, `07CBh`, `07E5h`, `1408h`, and `162Bh`.

## Finding

`07E5h` is not a standalone collision routine and does not calculate both `C281h` and `C282h` from scratch. It is an intentional-looking mid-routine entry into the shared helper beginning at `07CBh`.

### Shared helper beginning at 07CBh

The decoded path is:

```asm
07CB  LD   E,(IY+00h)       ; actor type/index
07CE  LD   D,00h
07D0  LD   HL,0828h
07D3  ADD  HL,DE            ; per-type signed X offset
07D4  LD   B,(IY+08h)       ; X integer
07D7  LD   C,(IY+06h)       ; Y integer
07DA  LD   A,(IY+10h)       ; horizontal velocity high byte
07DD  RLA                   ; sign -> carry
07DE  LD   A,(HL)           ; type-specific offset
07DF  JR   C,+2
07E1  NEG                   ; negate offset for opposite direction
07E3  ADD  A,B              ; X + signed offset
07E4  LD   B,A
07E5  DEC  C                ; shared tail begins here
07E6  CALL 0744h             ; clamp C: values >= C0h become 0
07E9  LD   (C283h),HL        ; preserve table pointer
07EC  LD   (C281h),A         ; first bounded coordinate
07EE  LD   A,F4h
07F0  ADD  A,C              ; (Y-1) - 0Ch, modulo 256
07F1  LD   C,A
07F2  CALL 0744h
07F5  LD   (C282h),A         ; second bounded coordinate
07F7  LD   D,A
07F8  LD   A,(C281h)
07FB  OR   D
07FC  RET
```

The clamp at `0744h` is exact:

```asm
0744  LD   A,C
0745  CP   C0h
0747  JR   C,+2
0749  XOR  A
074A  RET
```

Therefore, when called at `07CBh`, the helper forms:
- `C281h = clamp_C0(X + signed_type_offset)`
- `C282h = clamp_C0(Y - 13)`

where `clamp_C0(v)` returns `v` for unsigned `v < C0h`, otherwise zero. The first coordinate uses the actor subtype lookup at `0828h + (IY+0)` and the sign of `IY+10h`. The first three table bytes are `FAh`, `F7h`, and `3Eh` (signed offsets −6, −9, and +62), corresponding to observed actor-record indices 0, 1, and 2 in the existing run #15 pool snapshots. See [the 0828h lookup analysis](CAMEEL_COORDINATE_LOOKUP_0828_2026-11-19.md).

### Mid-routine entry at 07E5h

The call at `1408h` enters at the `DEC C` instruction, bypassing the type/X calculation. Its caller has loaded `C=(IY+6)`, with `IY=C440h`, so the suffix computes:

- `C281h = clamp_C0(Y - 1)`
- `C282h = clamp_C0(Y - 13)`
- return `A = C281h OR C282h`

The caller then executes `AND E0h` at `140Bh`. This is a coordinate-range test on the high three bits of the OR result, not a collision-bitfield test.

Exhaustive evaluation of all 256 possible Y bytes gives:

- `(C281 OR C282) AND E0h == 0` for `Y=00h..20h`.
- It is nonzero for `Y=21h..CCh`.
- It is zero again for `Y=CDh..FFh`.

Thus the branch at `140Bh` is true exactly for `21h <= Y <= CCh`. The result follows from the ROM's unsigned clamp and 8-bit arithmetic; it does not depend on an emulator observation.

### Call-site comparison

- `162Bh`: `CALL 07CBh; AND E0h; CALL NZ,0AD9h`. This uses the complete type-offset/X plus Y-bound helper in the state-13 actor path.
- `1408h`: `CALL 07E5h; AND E0h; JR Z,...`. This enters only the Y-bound suffix in the state-12 movement path.
- `07A6h` is a separate Y-clamp helper with direct callers at `0D44h`, `11D2h`, and `152Ch`; it must not be conflated with the `07CBh/07E5h` entry pair. It leaves B=X+5 and stores the clamped Y value twice. See [the 07A6h analysis](CAMEEL_COORDINATE_GATE_07A6_2026-11-19.md).

At `13F2h–1407h`, the `1408h` caller also computes an X/velocity-derived value into B. The called suffix does not read B, and the remaining caller path does not consume it after return. This is an apparent dead/vestigial calculation in this path; its historical purpose is unknown. Do not assign it a role in the Y gate.

## Correction to earlier working interpretation

Any earlier description of `07E5h` as computing a second coordinate while OR-ing a previously produced/stale `C281h` is superseded. The exact entry instruction is `DEC C`; this call overwrites both `C281h` and `C282h` from the current Y byte. The stale-scratch hypothesis is therefore not supported for the `1408h` call path.

## Confidence and limits

- **High confidence:** instruction boundaries and formulas at `07CBh–07FCh`, clamp semantics at `0744h`, call-site addresses, and the exhaustive Y range.
- **Medium confidence:** describing the result as a vertical playfield/range gate. The arithmetic is certain, but its game-level purpose requires tracing all callers and the surrounding state transitions.
- **Open:** why the `1400h` caller computes B before entering the Y-only suffix; exact geometric meaning of the subtype-dependent X offset; and whether the coordinate intervals correspond to camera, collision, sprite, or actor-validity boundaries.

## Reproduction

ROM signature checks:

```python
assert rom[0x07CB:0x07FD] == bytes.fromhex(
    "FD 5E 00 16 00 21 28 08 19 FD 46 08 FD 4E 06 FD 7E 10 "
    "17 7E 38 02 ED 44 80 47 0D CD 44 07 22 83 C2 32 81 C2 "
    "3E F4 81 4F CD 44 07 32 82 C2 57 3A 81 C2 B2 C9"
)
assert rom[0x1408:0x140F] == bytes.fromhex("CD E5 07 E6 E0 28 0F")
assert rom[0x162B:0x1633] == bytes.fromhex("CD CB 07 E6 E0 C4 D9 0A")
```

No dynamic test was needed to resolve the arithmetic. A future runtime test should target a remaining semantic question, not repeat this static calculation.
