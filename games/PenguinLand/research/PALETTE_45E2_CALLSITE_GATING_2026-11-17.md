# Penguin Land 45E2h CRAM call-site gating — 2026-11-17

## Scope and evidence boundary

The 32-byte source block at physical ROM offset 45E2h is a statically identified
candidate CRAM upload. Its call instruction is at logical CPU address 4573h in
the mapped ROM window. This note records the surrounding control flow and the
latest dynamic breakpoint result. It does not assign a functional name to the
palette or the state variables.

Pinned original ROM:
- Size: 131,072 bytes.
- SHA-256: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.

The observed mapper mapping during the relevant Gearsystem traces is 8 KiB
segments 002/003 in CPU window 4000h–7FFFh. The target instruction at 4573h
lies in segment 002.

## Static disassembly

Bytes at physical/logical address 454Ah onward:

```asm
454A 3A 0E C1    LD A,(C10Eh)
454D B7          OR A
454E CA 94 45    JP Z,4594h

4551 3A B2 C1    LD A,(C1B2h)
4554 B7          OR A
4555 20 28       JR NZ,457Fh

4557 01 01 80    LD BC,8001h
455A CD F0 04    CALL 04F0h
455D CD B9 05    CALL 05B9h
4560 CD B4 45    CALL 45B4h
4563 CD 9C 45    CALL 459Ch
4566 3E 01       LD A,01h
4568 32 B2 C1    LD (C1B2h),A
456B 3E 80       LD A,80h
456D 32 B3 C1    LD (C1B3h),A
4570 21 E2 45    LD HL,45E2h
4573 CD C8 05    CALL 05C8h
4576 01 01 E0    LD BC,E001h
4579 CD F0 04    CALL 04F0h
457C C3 CF 00    JP 00CFh

457F 3A 14 C1    LD A,(C114h)
4582 E6 30       AND 30h
4584 20 0E       JR NZ,4594h
4586 21 B3 C1    LD HL,C1B3h
4589 35          DEC (HL)
458A C2 CF 00    JP NZ,00CFh
458D AF          XOR A
458E 32 B2 C1    LD (C1B2h),A
4591 32 B3 C1    LD (C1B3h),A
4594 3E 10       LD A,10h
4596 32 10 C1    LD (C110h),A
4599 C3 CF 00    JP 00CFh
```

### Established branch conditions

The CALL at 4573h executes only if both conditions are true:

1. `C10Eh != 0` (otherwise the JP Z at 454Eh jumps to 4594h).
2. `C1B2h == 0` (otherwise the JR NZ at 4555h skips the upload and enters the 457Fh timer/latch path).

Immediately before the palette upload, the code sets:
- `C1B2h = 01h`
- `C1B3h = 80h`

The 457Fh path checks `C114h & 30h`. If the result is zero, it decrements C1B3h; when the counter reaches zero, it clears both C1B2h and C1B3h. If the mask is nonzero, it skips the decrement and proceeds to 4594h.

This is a latch/countdown pattern. Its exact gameplay meaning is not yet established.

## C10Eh initialization candidate

The ROM contains the following code at 0181h:

```asm
0181 3E 01       LD A,01h
0183 32 0E C1    LD (C10Eh),A
0186 3E F5       LD A,F5h
0188 D3 3F       OUT (3Fh),A
018A DB DD       IN A,(DDh)
018C E6 C0       AND C0h
018E FE C0       CP C0h
0190 C0          RET NZ
0191 3E 55       LD A,55h
0193 D3 3F       OUT (3Fh),A
0195 DB DD       IN A,(DDh)
0197 E6 C0       AND C0h
0199 B7          OR A
019A C0          RET NZ
019B 3E FF       LD A,FFh
019D D3 3F       OUT (3Fh),A
019F AF          XOR A
01A0 32 0E C1    LD (C10Eh),A
01A3 C9          RET
```

This routine initializes C10Eh to 1, samples port DDh under two writes to
port 3Fh, and clears C10Eh only if both tests pass. It is therefore a plausible
hardware/port-detection gate for the 4573h upload.

**Hypothesis, not yet confirmed:** the Gearsystem execution environment may
leave C10Eh=0 after this port test, which would make the JP Z at 454Eh bypass
the 45E2h upload. A second possible explanation is that C1B2h is already set
when the active-gameplay observation window begins.

Do not label C10Eh as a specific peripheral flag, or C1B2h/C1B3h as a named
gameplay effect, until runtime values and consumers are correlated.

## Dynamic evidence

- Gearsystem run [43990053156](https://github.com/erebos007/sms2msx-/actions/runs/43990053156):
  4573h not reached during a 12-second Round 01 active-gameplay window.
- Gearsystem run [43990771808](https://github.com/erebos007/sms2msx-/actions/runs/43990771808):
  4573h not reached in the same window; the known control breakpoint at 00D8h
  was hit on the first poll. This confirms that the breakpoint/polling method
  works. The target branch was not taken during that window.

These observations do not prove that the call site is never executed. The
scenario still uses frame-stepped startup before entering the continuous
breakpoint-polling window, so an earlier execution could be missed if
`debug_step_frame` does not honor execution breakpoints.

## Next validation

1. Add `list_memory_areas` to a Gearsystem scenario, identify the CPU
   `rom_ram` area ID, then read C10Eh, C1B2h and C1B3h after reset, Round
   Select and level entry.
2. Keep the 4573h breakpoint active while advancing through startup with
   continuous execution. Use controller input while execution is running
   (press/release) rather than relying exclusively on frame stepping.
3. Identify the entry/caller/dispatch path for the routine at 454Ah and the
   condition that makes C10Eh nonzero.
4. If 4573h is reached, verify HL=45E2h before stepping over CALL 05C8h and
   match the resulting 32-byte CRAM upload against the manifest SHA-256.

Do not write C10Eh or C1B2h artificially to force the path; preserve the
original hardware-detection and game-state semantics.
