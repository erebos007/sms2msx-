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

## C10Eh initialization — Japanese/export region flag

The routine at 0181h–01A1h is the standard Master System TH-line region detector. SMS Power documents the same sequence and explicitly defines its result as 1 for Japanese and 0 for export: [Region Detection](https://www.smspower.org/Development/RegionDetection).

```asm
017F 3E 01       LD A,01h
0181 32 0E C1    LD (C10Eh),A
0184 3E F5       LD A,F5h
0186 D3 3F       OUT (3Fh),A
0188 DB DD       IN A,(DDh)
018A E6 C0       AND C0h
018C FE C0       CP C0h
018E C0          RET NZ
018F 3E 55       LD A,55h
0191 D3 3F       OUT (3Fh),A
0193 DB DD       IN A,(DDh)
0195 E6 C0       AND C0h
0197 B7          OR A
0198 C0          RET NZ
0199 3E FF       LD A,FFh
019B D3 DE       OUT (DEh),A
019D AF          XOR A
019E 32 0E C1    LD (C10Eh),A
01A1 C9          RET
```

Semantics: initialize C10Eh=1 (Japanese fallback); drive both TH lines high with F5h and require `(IN DDh & C0h)==C0h`; drive both low with 55h and require `(IN DDh & C0h)==0`. A mismatch returns early leaving 1; matching both levels reaches the success path, writes FFh to DEh and clears C10Eh=0 (export). The ROM writes to DEh, not 3Fh, so do not claim it restores TH lines. Port semantics: [SMS Power Peripheral Ports](https://www.smspower.org/Development/PeripheralPorts).

This is a confirmed semantic identification, not merely a generic peripheral-detection hypothesis.

## Dynamic evidence — write watchpoint and disassembly

Gearsystem 3.9.25 run [44077034865](https://github.com/erebos007/sms2msx-/actions/runs/44077034865), commit `32d9d90814aab93e317e289ad1bf48e4518ca810`, artifact `gearsystem-mcp-44077034865-1`, set a write watchpoint on logical RAM C10Eh from reset.

1. PC 007Ah: startup LDIR zero-fill of RAM beginning at C100h.
2. PC 0184h: immediately after 0181h/0183h set C10Eh=1, before the TH-line tests.
3. PC 01A1h: immediately after 019Eh clears C10Eh=0. Both TH-line comparisons succeeded; Gearsystem selected export.

The earlier snapshots showing C10Eh=0 in title, Round Select, level presentation and gameplay are explained: Gearsystem ran the export-region success path. The 4573h breakpoint not firing was expected, not evidence of a broken breakpoint.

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

1. Capture the native Gearsystem CPU/I/O trace for the two DDh reads and 3Fh writes.
2. Preserve the unmodified export-region run as baseline.
3. In a separately named **forced-region diagnostic only**, set C10Eh=1 after startup, leave C1B2h untouched, and test whether 4573h is reached with HL=45E2h.
4. If reached, step over CALL 05C8h and compare the 32-byte CRAM upload against the ROM block/hash.
5. Treat this as a forced-state branch test, not native Japanese-region emulation. Do not promote the forced state into production behavior or assume the Japanese-only palette is required by the USA/Europe release.

## I/O trace confirmation and forced-branch timing

Gearsystem run [44078730291](https://github.com/erebos007/sms2msx-/actions/runs/44078730291), commit `d7bebe6f487c81629f26cf1f1bd92f4ae0c34851`, artifact `gearsystem-mcp-44078730291-1`, captured the actual startup I/O reads:

- After `OUT (3Fh),F5h`, `IN (DDh)` returned `FFh`; masked with `C0h` this is `C0h`.
- After `OUT (3Fh),55h`, `IN (DDh)` returned `3Fh` (raw `FFh`, control `55h`); masked with `C0h` this is `00h`.
- The RAM read after the third write confirmed `C10Eh=00h`.

This directly confirms the export signature in the Gearsystem run, not just the inferred branch from PC. The recorded trace lines are:
```
[INP] READ P2 Joypad PORT B ($DD) -> $FF Control:$F5
[INP] READ P2 Joypad PORT B ($DD) -> $3F Raw:$FF Control:$55
```

The first forced-gate probe (scenario v1) set `C10Eh=1` only after gameplay was already active. It did not hit `4573h` within its 12-second window and remained in the VBlank wait loop at `00D8h`. This is a timing-negative control: the call site is not evaluated in that late window, so it does not test the gate itself. Scenario v2 now sets the flag immediately after the native region detector clears it, at PC `01A1h`, before continuing through title and Round 01. This remains a forced-state diagnostic, not native Japanese-region emulation.
