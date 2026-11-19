# Penguin Land — callable 078Eh prefix and caller 106Eh (2026-11-19)

## Provenance

- ROM: Penguin Land (USA/Europe), 131,072 bytes.
- SHA-256: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- Method: raw-byte inspection and direct CALL-target scan of the ROM.
- No new emulator or GitHub Actions execution.

## Correction: the prefix is reachable

The earlier `07A6h` report described the `078Ch–07C8h` prefix as having no direct CALL target. That was an incorrect target address: the callable entry is `078Eh`, not `078Ch`. A direct `CALL 078Eh` exists at `106Eh`.

The callable prefix is:

```asm
078E  LD   A,(IY+06h)       ; Y integer
0791  CP   C0h
0793  JP   NC,07C3h         ; outside upper bound -> clear both scratch bytes, RET
0796  LD   B,(IY+08h)       ; X integer
0799  LD   C,(IY+06h)       ; Y integer
079C  LD   A,(IY+0Eh)       ; vertical velocity high byte
079F  RLA                   ; sign bit -> carry
07A0  JR   NC,07A6h
07A2  LD   A,F0h
07A4  ADD  A,C              ; C := Y-16 modulo 256
07A5  LD   C,A
07A6  ; falls into the common helper decoded in CAMEEL_COORDINATE_GATE_07A6
```

Thus this entry conditionally shifts the Y sample upward by 16 pixels when the signed vertical-velocity high byte is negative (sign bit set). It then falls through into `07A6h`, which clamps that same C value twice, stores it in `C281h/C282h`, returns `B=X+5`, and returns the clamped Y in A.

The early branch at `0793h` targets `07C3h`, whose bytes clear both scratch values and return. It is therefore an explicit out-of-range early exit.

## Caller 106Eh

The direct caller lies in the routine beginning at `105Bh`:

```asm
105B  LD   IX,C580h
1060  LD   B,(IY+08h)
1063  LD   A,(IY+06h)
1066  ADD  A,F0h
1068  LD   C,A
1069  CALL 0C37h
106C  JR   C,10AAh
106E  CALL 078Eh
1071  AND  E0h
1073  JP   Z,110Bh
1076  LD   B,(IY+08h)
1079  LD   A,(IY+06h)
107C  ADD  A,F0h
107E  LD   C,A
1080  CALL 0744h
1083  AND  E0h
1085  CP   40h
1087  JR   NZ,109Ch
...
```

The caller first constructs a Y−16 candidate in C and invokes a separate test at `0C37h`. If that test does not take the carry branch, it invokes `078Eh`, which may subtract another 16 based on vertical-velocity sign before applying the `07A6h` clamp. It tests the result with `AND E0h`; zero branches to `110Bh`.

The caller then independently recomputes Y−16, clamps it through `0744h`, and tests the high coordinate bits against `40h`. These are two distinct vertical samples/tests; do not collapse them into one generic collision test.

## What is established and what is not

- **High confidence:** `078Eh` is directly called at `106Eh`; its prefix tests Y against `C0h`, conditionally subtracts 16 according to the sign of vertical velocity, and falls through into `07A6h`.
- **High confidence:** the early `JP NC,07C3h` clears both scratch bytes and returns.
- **Medium confidence:** the caller uses the shifted coordinate as a vertical movement/edge gate. The arithmetic and branch are certain; the gameplay label needs tracing of the enclosing actor routine and its branch destinations.
- **Open:** full semantic role of the `0C37h` test immediately preceding this call, and the meaning of the later `40h` threshold.

## Reproduction signatures

```python
assert rom[0x078E:0x07A6] == bytes.fromhex(
    "FD 7E 06 FE C0 D2 C3 07 FD 46 08 FD 4E 06 FD 7E 0E 17 30 04 3E F0 81"
)
assert rom[0x106E:0x1076] == bytes.fromhex("CD 8E 07 E6 E0 CA 0B 11")
assert rom[0x07C3:0x07CC] == bytes.fromhex("AF 32 81 C2 32 82 C2 C9")
```
