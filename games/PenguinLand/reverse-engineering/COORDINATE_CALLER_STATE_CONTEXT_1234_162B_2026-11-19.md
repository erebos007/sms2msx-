# Penguin Land — state context of coordinate gates 1234h and 162Bh (2026-11-19)

## Provenance

- ROM: Penguin Land (USA/Europe), 131,072 bytes.
- SHA-256: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- Method: direct ROM byte inspection; actor state-dispatch table at `1B5Ch`; no new emulator/Actions run.

## Key result

The different post-call tests at `1234h` and `162Bh` are not two variants inside one actor routine. They belong to two different actor records and state handlers:

- `1234h` is inside handler `122Ch`, actor record `C400h`, state `04h` (player/Penguin actor state machine).
- `162Bh` is the entry of handler `162Bh`, actor record `C440h`, state `13h` (secondary/egg-objective actor candidate state machine).

The state dispatch table at `1B5Ch` maps state `04h` to `122Ch`; state `13h` (decimal 19) maps to `162Bh`. The state-13 mapping is consistent with the previously validated C440 state sequence 11h→12h→13h→14h.

## 1. Player actor state 04h: 122Ch

Relevant bytes:

```asm
122C  LD   A,(C114h)
122F  BIT  4,A
1231  JP   NZ,0E62h
1234  CALL 07CBh
1237  LD   A,(C281h)
123A  AND  E0h
123C  CALL NZ,0AD9h       ; clear this actor's horizontal velocity
123F  CALL 0A6Eh           ; integrate horizontal velocity into X
1242  CALL 0A82h           ; integrate vertical velocity into Y
1245  LD   IX,C440h        ; other actor
1249  CALL 0BEEh           ; pair/collision interaction
124C  JR   NC,124Fh
124E  RET
...
```

The helper runs with IY pointing at the current actor record, i.e. C400h in this state handler. It calculates the direction-dependent X candidate in C281h and the Y−13 candidate in C282h. This state handler intentionally tests only C281h before clearing horizontal velocity. It then integrates the actor's movement and invokes the pair interaction with C440h.

The omitted C282 test is therefore a property of this player-state handler's chosen movement constraint. It is not evidence that C282 is stale or unavailable: `07CBh` has written both values. The caller simply selects the X-side candidate for this decision.

## 2. Secondary actor state 13h: 162Bh

Relevant bytes:

```asm
162B  CALL 07CBh
162E  AND  E0h             ; A = C281 OR C282, masked
1630  CALL NZ,0AD9h        ; clear this actor's horizontal velocity
1633  CALL 17DEh
1636  CALL 0A6Eh           ; integrate horizontal velocity into X
1639  CALL 0A82h           ; integrate vertical velocity into Y
163C  LD   IX,C400h        ; player actor
1640  CALL 0BEEh           ; pair/collision interaction
...
```

Here IY points at C440h and IX is explicitly set to C400h for the subsequent pair interaction. Unlike the player state-04 handler, this state-13 handler applies the combined predicate `(C281 OR C282) AND E0h` before stopping horizontal movement.

The extra `CALL 17DEh` is state-specific bookkeeping before the common horizontal/vertical integration and pair interaction. It updates the word at C28Ch by adding the actor's horizontal velocity word (IY+0Fh/+10h). Its precise semantic label is not established; the data flow itself is direct.

## 3. Why the predicates differ

The code establishes a state-specific distinction:

| Handler | Current actor | Candidate test | Result |
|---|---|---|---|
| `122Ch` / state 04h | C400h player | `C281 AND E0h` | stop player horizontal velocity if X candidate is in the tested range |
| `162Bh` / state 13h | C440h secondary actor | `(C281 OR C282) AND E0h` | stop secondary actor horizontal velocity if either candidate is in the tested range |

This is consistent with different movement constraints for the two actors. It does **not** yet prove that the second condition is a two-axis collision test: C282 is a Y−13 sample, and the OR only asks whether either clamped sample falls in the selected coordinate interval. The safest semantic description remains “state-specific movement/range gate”.

## 4. Confidence and limits

- **High:** state-table mapping of C400 state 04h to 122Ch and C440 state 13h to 162Bh; caller register setup; distinct C281-only versus C281-OR-C282 predicates; both paths integrate movement and then call 0BEE with the other actor in IX.
- **High:** 17DE adds the actor horizontal velocity word to C28Ch.
- **Medium:** the distinction reflects actor-specific movement constraints. This is a plausible interpretation of the different candidate tests, but their exact game design intent remains unproven.
- **Open:** full semantics of the 0BEE pair-interaction routine and the role of C28Ch in the state-13 path.

## Reproduction signatures

```python
assert rom[0x1234:0x124C] == bytes.fromhex(
    "CD CB 07 3A 81 C2 E6 E0 C4 D9 0A CD 6E 0A CD 82 0A "
    "DD 21 40 C4 CD EE 0B"
)
assert rom[0x162B:0x1643] == bytes.fromhex(
    "CD CB 07 E6 E0 C4 D9 0A CD DE 17 CD 6E 0A CD 82 0A "
    "DD 21 00 C4 CD EE 0B"
)
assert rom[0x17DE:0x17EC] == bytes.fromhex(
    "FD 56 10 FD 5E 0F 2A 8C C2 19 22 8C C2"
)
```
