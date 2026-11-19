# Penguin Land — 0C37 point test and IX+23 response consumers (2026-11-19)

## Provenance

- ROM SHA-256: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- Method: static byte-level tracing of `0C37h`, its caller at `1069h`, the indirect event dispatch at `5649h`, and the two IX+23 readers at `5787h` and `57B1h`.
- No new emulator or Actions run.

## 1. 0C37h is a point-in-rectangle test

The caller at `1060h–1073h` sets `IX=C580h`, constructs `B=(IY+8)` (X) and `C=(IY+6)-16` (Y−16), then calls `0C37h`:

```asm
1060  LD   B,(IY+08h)
1063  LD   A,(IY+06h)
1066  ADD  A,F0h
1068  LD   C,A
1069  CALL 0C37h
106C  JR   C,10AAh
106E  CALL 078Eh
1071  AND  E0h
1073  JP   Z,110Bh
```

The helper at `0C37h`:

```asm
0C37  LD   H,C
0C38  LD   L,C
0C39  CALL 0C9Dh        ; DE = IX vertical interval
0C3C  CALL 0C88h        ; point-in-interval
0C3F  RET  NC           ; fail vertical test
0C40  LD   H,B
0C41  LD   L,B
0C42  CALL 0CB4h        ; DE = IX horizontal interval
0C45  CALL 0C88h
0C48  RET
```

The `0C88h` comparator returns carry when the point H=L lies within the half-open interval [D,E). Therefore `0C37h` returns carry only when the candidate point (X, Y−16) lies inside the IX actor's vertical and horizontal intervals. In this caller IX is C580h. The branch to `10AAh` is the collision/interaction path; otherwise execution continues into the vertical-velocity-adjusted `078Eh` gate.

This confirms that the `078Eh` call is not itself the pairwise collision test: a separate point-in-rectangle test has already been performed.

## 2. IX+23 is consumed by a VDP-address selection path

The pair interaction routine `0BEEh` writes the interacting actor's subtype/index from `(IY+0)` into `(IX+23h)` only when both geometric tests pass.

Two downstream readers are present in the event/VDP handler code:
- `5787h`: `LD A,(IX+23h)`, then uses it as the low byte of an address whose high byte is read from RAM field `DD7Bh`; it loads the VDP address selector from `DD6Eh` and calls `59FFh`.
- `57B1h`: same pattern, but uses address high-byte field `DD9Bh` and selector `DD8Eh`.

The helper at `59FFh` programs the VDP address through port `7Fh) from HL and C. Thus the subtype/index selects a table-derived VRAM destination for the response/update path. The following instructions manipulate control bits in `DD6Dh` or `DD8Dh` and write VDP control values.

The code is reached through an indirect event dispatch: `557Ah` can jump to `5649h`; the dispatcher at `5649h` indexes the handler table beginning at `5663h). The pointer table includes `5757h`, the entry containing the two IX+23 readers. This explains why a direct CALL/JP scan did not locate the handler entry.

**Interpretation:** the subtype recorded by `0BEEh` is subsequently used to select a VRAM response destination. This is strong evidence that the actor-pair interaction result drives a subtype-dependent visual update. It does not yet prove the exact visible effect (tile replacement, animation frame, or another VDP-side update).

## 3. Confidence and limits

- **High:** `0C37h` tests a point against both IX coordinate intervals; in its caller IX=C580h and the point is (IY.X, IY.Y−16).
- **High:** `IX+23h` is read at `5787h` and `57B1h`, used in table-derived address construction, and passed to the VDP address helper `59FFh`; event code F2h selects this handler through the 5663h table.
- **Medium-high:** this is a subtype-dependent visual response to the pair interaction detected by `0BEEh). The data flow is direct; exact screen-level effect is not yet confirmed.
- **Open:** identify how the event-service records at `DD6Dh/DD8Dh` update `DD7Bh/DD9Bh` and selectors `DD6Eh/DD8Eh`, the event values dispatched at `5649h`, and the exact VRAM region/patterns affected.

## Reproduction signatures

```python
assert rom[0x0C37:0x0C49] == bytes.fromhex(
    "61 69 CD 9D 0C CD 88 0C D0 60 68 CD B4 0C CD 88 0C C9"
)
assert rom[0x1060:0x1076] == bytes.fromhex(
    "FD 46 08 FD 7E 06 C6 F0 4F CD 37 0C 38 3C CD 8E 07 E6 E0 CA 0B 11"
)
assert rom[0x5667:0x5669] == bytes.fromhex("57 57")
assert rom[0x5579:0x557C] == bytes.fromhex("D2 49 56")
assert rom[0x5787:0x5792] == bytes.fromhex(
    "DD 7E 23 66 6F 3A 6E DD CD FF 59"
)
assert rom[0x57B1:0x57BC] == bytes.fromhex(
    "DD 7E 23 66 6F 3A 8E DD CD FF 59"
)
assert rom[0x59FF:0x5A11] == bytes.fromhex(
    "4F 7D E6 0F B1 D3 7F 7D E6 F0 B4 0F 0F 0F 0F D3 7F C9"
)
```
