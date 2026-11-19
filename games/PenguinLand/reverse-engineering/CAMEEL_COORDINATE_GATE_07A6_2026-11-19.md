# Penguin Land — 07A6 shared coordinate helper analysis (2026-11-19)

## Provenance

- ROM: Penguin Land (USA/Europe), 131,072 bytes.
- SHA-256: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- Method: byte-level inspection of the mounted ROM; no emulator or Actions execution.
- Exact signatures checked at `0744h`, `07A6h`, `0D44h`, `11D2h`, and `152Ch`.

## 1. Helper semantics

The helper at `07A6h` is:

```asm
07A6  LD   A,FBh
07A8  ADD  A,B             ; B := B - 5
07A9  LD   B,A
07AA  CALL 0744h           ; A := clamp(C)
07AD  LD   (C283h),HL
07B0  LD   (C281h),A
07B3  LD   A,0Ah
07B5  ADD  A,B             ; B := (original B - 5) + 10
07B6  LD   B,A             ; B := original B + 5
07B7  CALL 0744h           ; A := clamp(C), again
07BA  LD   (C282h),A
07BD  LD   D,A
07BE  LD   A,(C281h)
07C1  OR   D
07C2  RET
```

The callee `0744h` is:

```asm
0744  LD   A,C
0745  CP   C0h
0747  JR   C,+2
0749  XOR  A
074A  RET
```

Consequently, for a direct call to `07A6h` with incoming `B=X`, `C=Y`:

- `B` returns as `X+5` modulo 256.
- `C` is unchanged.
- `C281h = clamp_C0(Y)`.
- `C282h = clamp_C0(Y)` (same value, not an independent coordinate).
- `A` returns as `clamp_C0(Y)`.
- `clamp_C0(v)=v` for unsigned `v<C0h`, otherwise zero.
- `HL` is copied to `C283h`.

The duplicate scratch values are therefore redundant for the direct `07A6h` entry. They are not an X/Y rectangle. The B-register side effect is distinct and potentially useful to the caller; no claim is made that it is dead.

Exhaustive evaluation of all 256 Y values shows the caller test `(C281 OR C282) AND E0h` is nonzero exactly for `20h <= Y <= BFh`. It is zero for `00h..1Fh` and `C0h..FFh`.

## 2. Three direct call sites

All three direct call sites use `B=(IY+8)` and `C=(IY+6)` before calling `07A6h`.

| Call | Caller context | Post-call use |
|---|---|---|
| `0D44h` | Actor state-02 update path | Tests the clamped Y result with `AND E0h`; then applies a second Y-nibble test (`AND F0h / CP B0h`). Continues through the input/collision update path. B is not restored at the call site. |
| `11D2h` | Actor movement/state transition path | Tests the clamped Y result; then applies `AND F0h` tests against `B0h` and `E0h`. B is not restored at the call site. |
| `152Ch` | Actor collision/environment path | Pushes BC before the call and pops BC immediately after the `AND E0h` test. The helper's B/C side effects are intentionally discarded at this call site; only scratch result/flags are used. |

The first two call sites may consume returned `B=X+5` later in their respective paths; this report does not assign a semantic role without full register-liveness proof. The third explicitly preserves its original BC.

## 3. Relationship to the code preceding 07A6h

The bytes at `078Eh–07C8h` contain a separate, directly reachable entry/path (corrected by the later [078Eh caller analysis](COORDINATE_HELPER_ENTRY_078E_AND_CALLER_106E_2026-11-19.md)):

- It checks `(IY+6) < C0h`; otherwise branches to `07C3h`, which clears both `C281h` and `C282h` and returns.
- It loads `B=(IY+8)`, `C=(IY+6)), and tests the sign of `(IY+0Eh)` through `RLA`.
- If the sign path is taken, it adds `F0h` to C (subtracts 16 modulo 256).
- It then falls through into `07A6h`.

This prefix is not executed by the three direct `CALL 07A6h` sites. It is reached by a direct `CALL 078Eh` at `106Eh`. Do not conflate its optional Y−16 adjustment with the direct `07A6h` calls.

## 4. Comparison with 07CBh/07E5h

- `07A6h` direct entry clamps the same incoming Y coordinate twice and leaves B=X+5.
- `07CBh` is a separate helper: it indexes `0828h` using `(IY+0)`, computes a signed type-dependent X offset from `(IY+8)`, and computes Y−13.
- `07E5h` is an interior entry into the latter helper at `DEC C`; its `1408h` call computes Y−1 and Y−13.
- Do not interpret the shared scratch addresses `C281h/C282h` as fixed semantic variables. Their meaning is call-path-dependent.

## 5. Confidence and open questions

- **High:** `07A6h` byte decode, clamp semantics, returned B/C effects, three direct call sites, and exact `20h..BFh` test range.
- **Medium:** the range test represents a vertical actor-validity/playfield gate. The exact game-level purpose remains open.
- **Open:** register liveness of returned B at `0D44h` and `11D2h`; the full gameplay meaning of the `078Eh` vertical-velocity-adjusted path; and semantic meaning of the `0828h+(IY+0)` table lookup used by `07CBh`.

## Reproduction signatures

```python
assert rom[0x07A6:0x07C3] == bytes.fromhex(
    "3E FB 80 47 CD 44 07 22 83 C2 32 81 C2 3E 0A 80 47 "
    "CD 44 07 32 82 C2 57 3A 81 C2 B2 C9"
)
assert rom[0x0D3E:0x0D47] == bytes.fromhex("FD 46 08 FD 4E 06 CD A6 07")
assert rom[0x11C7:0x11D5] == bytes.fromhex("FD 46 08 FD 4E 06 CD 37 0C DA E9 11 CD A6 07")
assert rom[0x1525:0x1532] == bytes.fromhex("FD 46 08 FD 4E 06 C5 CD A6 07 E6 E0 C1")
```
