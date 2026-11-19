# Penguin Land — actor-pair interaction 0BEEh and C28Ch tracking word (2026-11-19)

## Provenance

- ROM: Penguin Land (USA/Europe), 131,072 bytes.
- SHA-256: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- Method: static byte-level trace of `0BEEh`, its comparison/coordinate helpers, both callers, and all direct references to `C28Ch/C28Dh`.
- No new emulator or GitHub Actions run.

## 1. 0BEEh is a two-axis actor-pair overlap test

The two state handlers call `0BEEh` after setting IX to the other actor:
- C400 state 04 (`122Ch`): IX=C440h, IY remains C400h.
- C440 state 13 (`162Bh`): IX=C400h, IY remains C440h.

The routine is:

```asm
0BEE  LD   A,(IY+12h)
0BF1  JR   +1             ; skips the following XOR A byte
0BF3  XOR  A
0BF4  ADD  A,(IY+06h)
0BF7  ADD  A,(IY+11h)
0BFA  LD   H,A
0BFB  LD   L,A
0BFC  CALL 0C9Dh           ; build DE from IX vertical bounds
0BFF  CALL 0C88h           ; point-in-interval test
0C02  JR   NC,0C17h        ; no vertical overlap
0C04  CALL 0CA9h           ; build HL/DE from horizontal bounds
0C07  CALL 0C88h           ; interval-overlap test
0C0A  JR   NC,0C17h        ; no horizontal overlap
0C0C  LD   (IX+22h),01h    ; collision/interaction flag
0C10  LD   A,(IY+00h)
0C13  LD   (IX+23h),A      ; interacting actor subtype/index
0C16  RET
0C17  LD   (IX+22h),00h
0C1B  RET
```

The comparison helper at `0C88h` implements an interval relation:
- If H >= D, it returns carry iff H < E.
- If H < D, it compares L against D and complements carry, returning carry iff L >= D.
- Therefore for ordered endpoints H<=L and D<=E, carry is set when the two half-open intervals overlap: `H < E AND L >= D`.

In the first axis test, the IY-side sample is deliberately a point because H=L:
`point = IY.Y + (IY+11h) + (IY+12h)`.
The IX-side interval is:
`[IX.Y + (IX+11h), IX.Y + (IX+11h) + (IX+12h))`.

In the second axis test, `0CA9h` builds both horizontal intervals:
- IY: `[IY.X + (IY+13h), IY.X + (IY+13h) + (IY+14h))`
- IX: `[IX.X + (IX+13h), IX.X + (IX+13h) + (IX+14h))`

Only if the vertical point lies within the IX vertical interval **and** the horizontal intervals overlap does the routine set `(IX+22h)=1` and copy `(IY+0)` into `(IX+23h)`. Otherwise it clears `(IX+22h)`.

This is a genuine actor-pair geometric interaction test, separate from the coarse coordinate-range gates at `07CBh`. The exact semantic interpretation of fields +11..+14 (anchor/extent convention) is not named here; the arithmetic and interval relation are directly established.

## 2. Why 1234h and 162Bh use different range gates

The earlier state-context report established:
- C400 state 04 tests only the direction-dependent X candidate C281 before movement.
- C440 state 13 tests C281 OR C282 before movement.

Both then integrate and call `0BEEh` with the other actor in IX. Therefore the `07CBh` predicate is a movement/range limiter, while `0BEEh` performs the separate two-axis actor-pair interaction test. Do not conflate the two mechanisms.

## 3. C28Ch/C28Dh is a fixed-point horizontal tracking coordinate

The C440 state-13 initialization at `1608h–1612h` performs:
- L = (IY+07h), the fractional X byte.
- H = (IY+08h) − 08h, an integer X anchor shifted left by eight pixels.
- Stores HL at `C28Ch` (little-endian).

The initialization at `14D6h–14E0h` also seeds `C28Ch=0000h` and `C28Dh=50h` in the earlier actor state setup; state 13 later overwrites the word from the current actor X coordinate.

The updater at `17DEh`:
1. Loads the actor horizontal velocity word from `(IY+0Fh)/(IY+10h)`.
2. Adds it to `(C28Ch)`.
3. Stores the updated 16-bit word back to `C28Ch`.
4. Computes `((C28Dh + 2) AND 1Ch) >> 2`, then adds 1 and stores the result in `(IY+20h)`.

The actor animation service at `3E56h` increments `(IY+20h)` once per service call, wraps it at 12, and uses it to index the frame-pair table at `3EEEh`, writing the selected pattern bytes to `C646h/C648h`. Thus +20 is an animation frame/phase field; `17DEh` re-seeds it from the horizontal position phase rather than leaving it as a free-running counter.

Other consumers read `C28Dh` as an integer coordinate component (for example `0F8Eh` and `181Fh` add small offsets and mask its low bits before table/threshold operations).

**Conclusion:** C28Ch is a 8.8-style horizontal position accumulator/anchor for this state path, initialized from actor X−8 and advanced by horizontal velocity. Confidence: high for the data flow and coordinate origin; medium for the exact gameplay/rendering role of the derived `IY+20h` field.

## 4. Confidence and limits

- **High:** `0BEEh` checks vertical and horizontal relations separately; `0C88h` is the interval-overlap primitive; success writes IX+22=1 and IX+23=IY+0; failure clears IX+22.
- **High:** `17DEh` advances C28Ch by the actor horizontal velocity; initialization uses the actor fractional X byte and integer X−8.
- **High:** +22 is a pairwise interaction flag and +23 records the other actor subtype/index.
- **High:** +20 is consumed as an animation frame/phase by the actor animation service; the phase seeded by 17DE is derived from horizontal position.
- **Open:** exact semantic naming of the actor extent fields +11..+14, and why the game synchronizes this actor's animation phase to its horizontal position.

## Reproduction signatures

```python
assert rom[0x0BEE:0x0C1C] == bytes.fromhex(
    "FD 7E 12 18 01 AF FD 86 06 FD 86 11 67 6F CD 9D 0C "
    "CD 88 0C 30 13 CD A9 0C CD 88 0C 30 0B DD 36 22 01 "
    "FD 7E 00 DD 77 23 C9 DD 36 22 00 C9"
)
assert rom[0x0C88:0x0C92] == bytes.fromhex("7C BA 30 04 7D BA 3F C9 BB C9")
assert rom[0x0C9D:0x0CA9] == bytes.fromhex("DD 7E 06 DD 86 11 57 DD 86 12 5F C9")
assert rom[0x0CA9:0x0CC0] == bytes.fromhex(
    "FD 7E 08 FD 86 13 67 FD 86 14 6F DD 7E 08 DD 86 13 57 DD 86 14 5F C9"
)
assert rom[0x17DE:0x17F9] == bytes.fromhex(
    "FD 56 10 FD 5E 0F 2A 8C C2 19 22 8C C2 3A 8D C2 "
    "C6 02 E6 1C 0F 0F 3C FD 77 20 C9"
)
```
