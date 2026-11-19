# Penguin Land — 07CB coordinate-helper callers (2026-11-19)

## Provenance

- ROM SHA-256: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- Existing run #15 actor-pool evidence: artifact ZIP SHA-256 `bc0e2f5a3f8b55f7056246103862679706787a5a094f7033e0f9b4084c94a473`.
- Static caller analysis only; no new emulator or Actions execution.

## Shared semantics

The full helper at `07CBh` computes:
- `C281h = clamp_C0(X + signed_offset[(IY+0)])`
- `C282h = clamp_C0(Y - 13)`
- `A = C281h OR C282h`

The subtype table at `0828h` has observed entries 0→`−6`, 1→`−9`, 2→`+62`. The offset is negated when the sign bit of `(IY+10h)` is clear and retained positive when that sign bit is set.

The shared clamp `0744h` returns a value unchanged for unsigned input below `C0h`, otherwise zero. The callers' `AND E0h` therefore tests whether at least one returned coordinate is in `20h..BFh`.

## Downstream helper 0AD9h

```asm
0AD9  XOR  A
0ADA  LD   (IY+0Fh),A
0ADD  LD   (IY+10h),A
0AE0  RET
```

This clears the actor's horizontal velocity word at offsets +0F/+10. It is not a collision resolver; it is a velocity-stop primitive.

## Six direct callers

| Call site | Immediate post-call operation | What is established |
|---|---|---|
| `0D6Ch` | `AND E0h; JR Z,...` | Branches on whether either clamped coordinate is in `20h..BFh`; later path continues through state-02 input/collision processing. |
| `112Bh` | `AND E0h; JR Z,...` | Same combined range predicate in a movement/state-transition path. |
| `1234h` | `LD A,(C281h); AND E0h; CALL NZ,0AD9h` | Uses only the first coordinate result; if it is in `20h..BFh`, clears the actor's horizontal velocity. |
| `12A7h` | `AND E0h; JR NZ,...` | Branches on the combined range predicate before a subsequent actor update. |
| `156Bh` | `AND E0h; JR Z,...` | Branches on the combined range predicate in a collision/environment path. |
| `162Bh` | `AND E0h; CALL NZ,0AD9h` | If either coordinate is in range, clears the actor's horizontal velocity. |

The call at `162Bh` is in the C440 state-13 handler; it explicitly combines the two coordinate candidates and stops horizontal movement when the predicate is true. At `1234h`, only `C281h` is used, so the X-side candidate alone gates velocity clearing.

## Interpretation

**High confidence:** the helper supplies call-path-dependent coordinate candidates for range gating. At least two consumers use the predicate to clear horizontal velocity. The `AND E0h` mask is not a collision bitfield; it is a coarse coordinate interval test.

**Medium confidence:** the mechanism is part of actor movement clamping / playfield-edge handling. The exact geometric contract remains open because different callers select either `C281h` alone or `C281h OR C282h`, and the helper uses an actor-subtype-dependent horizontal offset plus a fixed Y−13 candidate.

Do not translate this into a generic rectangle collision test without tracing each caller's full branch and register state.

## Next static targets

- Trace the six callers to identify which actor records reach each call and why they select `C281h` alone versus the OR result.
- The `078Eh` prefix is now confirmed reachable from `106Eh`; see the dedicated entry/caller report. Resolve the remaining semantics of its vertical-velocity-adjusted sample.
- C15A/C15D active clear paths are documented separately; the 216Ah block is probably orphaned.

