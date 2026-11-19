# Cameel timer startup gate — Gearsystem run #24 (2026-11-19)

## Provenance

- Scenario: `penguinland-cameel-startup-timer-frame-probe-v1`, version 1.
- Gearsystem workflow run: #24; artifact ID `14478543883`.
- Gearsystem: 3.9.25.
- ROM: Penguin Land (USA/Europe), 131072 bytes, SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- Artifact ZIP SHA-256: `af2f68a0b5fdabeeeb636da2c1f68153e8f3e1e748609bcefb5acb810648ac63`.
- Extracted report.json SHA-256: `9c0c6fab3f832b483c369218898a32bcac11bf19a45ad9e8d0b79c1780066641`.
- Status: `execution_completed`; `gameplay_validation=not_evaluated`; 675 emulated frames; 77 tool calls; 40 sequential one-frame RAM snapshots. This is exploratory instrumentation, not an assertion-backed gameplay test.

## Question

Why does the Cameel anti-idle counter `C181:C182` remain at `0800h` for startup frames 2–15 even though the egg horizontal velocity `C44F:C450` is already zero?

## Dynamic observations

Each observation reads memory area 7, offset `0100h`, size 1792 bytes, corresponding to the C100h–C7FFh RAM window. The following fields were decoded from the saved raw report.

| Sample | C15A | C15D | C181:C182 | C44F:C450 | C40F:C410 | C110 |
|---:|---:|---:|---:|---:|---:|---:|
| 1 | 00 | 00 | 0000 | 004E | 004E | 04 |
| 2 | 01 | 01 | 0800 | 0000 | 0000 | 01 |
| 3–14 | 01 | 01 | 0800 | 0000 | 0000 | 01 |
| 15 | 00 | 00 | 0800 | 0000 | 0000 | 01 |
| 16 | 00 | 00 | 07FF | 0000 | 0000 | 01 |
| 17 | 00 | 00 | 07FE | 0000 | 0000 | 01 |
| 40 | 00 | 00 | 07E7 | 0000 | 0000 | 01 |

The complete frame-by-frame sequence is deterministic across all 40 samples:
- Frame 1 is a transient post-start state: timer is zero and both velocity words are `004Eh`.
- Frame 2 loads the timer to `0800h`, clears both velocity words, and sets `C15A=C15D=1`.
- Frames 3–14 retain those flag and timer values.
- Frame 15 clears both flags; the timer still reads `0800h` in that snapshot.
- Frame 16 is the first sample with a decremented timer, `07FFh`.
- From frame 16 through frame 40, the timer decrements exactly once per sampled frame.

## Static code evidence

### Main game-loop gate

ROM offset/address `026Ah` contains:

```asm
026A  LD A,($C15A)
026D  OR A
026E  JP NZ,$214F
0271  CALL $0B1C
0274  CALL $29E7
```

Thus the call to the actor dispatcher and the Cameel timer at `0274h` is skipped whenever `C15A != 0`. The alternate path at `214Fh` calls `215Ch` (symbol: `scroll_state_dispatch`), then returns through the frame handshake at `00CFh`.

### Startup flag initialization

At `2017h`, the startup sequence contains:

```asm
2017  LD A,$0C
2019  LD ($C15C),A
201C  LD A,$01
201E  LD ($C15D),A
2021  LD ($C15A),A
2024  LD ($C110),A
2027  LD HL,$0000
202A  LD ($C175),HL
202D  CALL $2A7A       ; reload C181:C182 to 0800h
```

This directly explains why the counter is loaded while the game-loop diversion flag is active. The two flags `C15A` and `C15D` are both observed as 1 during frames 2–14 and both clear by frame 15.

### Timer body (unchanged)

At `29E7h`, the timer routine still tests:
- `C44F:C450 == 0`
- `C741 == 0`

If either test fails it reloads `0800h`; otherwise it decrements `C181:C182`. The startup `C15A` flag is not an additional condition inside that routine: it is an outer call-site gate that prevents the routine from being invoked.

## Conclusion

**Confirmed:** the 14-frame hold is not explained by the egg's initial velocity. The velocity word is zero from frame 2, but the game-mode loop is diverted while `C15A=1`. Once `C15A` clears, the timer begins decrementing on the next sampled frame.

**High confidence:** the outer `C15A` gate is the direct cause of the delayed timer start. This conclusion is supported independently by exact ROM bytes and 40 frame-by-frame RAM snapshots.

**Still open:** the complete semantic meaning and lifecycle of `C15A/C15D`, why the startup/scroll transition occupies precisely these sampled frames, and the full writer/control-flow map. Static direct-operand scan in the 128 KiB ROM found:
- Reads of `C15A`: `013Dh`, `0205h`, `026Ah`, `02A8h`.
- Writes of `C15A`: `0163h`, `16ACh`, `1711h`, `2021h`, `216Bh`, `2310h`.

The `215Ch` dispatcher selects `2178h` when `C15D=1`; its symbol is `scroll_window_initialize`. Do not infer the exact transition duration solely from symbol names. The startup frame trace does not include PC/instruction traces, so the exact per-frame path and flag writer responsible for the clear at frame 15 are not yet proven.

## Local validation performed

The mounted ROM SHA-256 was recomputed and matched the expected digest. Exact byte signatures at `026Ah`, `2017h`, `214Fh`, and `29E7h` all matched. No new GitHub Actions run was launched in this continuation.

The local runtime still has no complete Git checkout or DevLab; this report was validated against the ROM and downloaded artifact only. Do not claim `devlab/doctor.sh` or `devlab/validate-local.sh` was run.

## Next investigation

1. Trace the `C15A/C15D` writers at `0163h`, `16ACh`, `1711h`, `216Bh`, and `2310h`; identify the exact transition completion path that clears the flags.
2. Correlate `C15A/C15D` with the `214Fh/215Ch` alternate loop and frame IRQ service. Avoid assuming a fixed 14-frame scroll without identifying the state machine.
3. Decode the collision helper at `07E5h` and the `AND E0h` branch in `1400h`; identify the returned flag bits from the helper's actual callers and return construction.
4. Keep the existing run #24 artifact as evidence; do not repeat its 40-frame sampling.
5. Only design another Gearsystem run if static control-flow analysis cannot resolve the writer/caller relationship. If needed, instrument the exact PCs rather than adding another broad memory watchpoint.
