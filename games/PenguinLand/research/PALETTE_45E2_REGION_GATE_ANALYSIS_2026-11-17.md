# Penguin Land 45E2h palette gate — region detection established (2026-11-17)

C10Eh is the Japanese-region flag from the standard Master System TH-line region detector:
- `01h`: Japanese.
- `00h`: export.

The ROM routine at 0181h–01A1h matches the documented F5h/55h port-3Fh / port-DDh test. It initializes the flag to 1; drives both TH lines high; requires `DDh & C0h == C0h`; drives both low; requires `DDh & C0h == 0`. A mismatch returns leaving 1; success writes FFh to DEh and clears the flag. The ROM does not use the sample's final `OUT (3Fh),FFh`; it does not restore TH lines in that way.

References: [SMS Power Region Detection](https://www.smspower.org/Development/RegionDetection) and [Peripheral Ports](https://www.smspower.org/Development/PeripheralPorts).

Gearsystem 3.9.25 run [44077034865](https://github.com/erebos007/sms2msx-/actions/runs/44077034865), artifact `gearsystem-mcp-44077034865-1`, write-watchpointed C10Eh from reset:
1. PC 007Ah: startup LDIR zero-fill.
2. PC 0184h: after the routine provisionally writes C10Eh=1.
3. PC 01A1h: after the routine clears C10Eh=0; both TH comparisons succeeded, so Gearsystem selected export.

Thus the 454Ah gate correctly skips the 4573h/45E2h upload in export region. The previous timeout was expected branch behavior, not a broken breakpoint.

Next: preserve export run as baseline; run the separate forced-C10Eh=1 diagnostic, leave C1B2h unchanged, verify 4573h with HL=45E2h and CRAM writes. This is a forced-state branch test, not native Japanese-region emulation. Do not promote the forced state into production behavior or assume the Japanese-only palette is required by the USA/Europe release.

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


## Forced Japanese-gate probe v2 — runtime confirmation

Gearsystem MCP Lab #44080293687, artifact `gearsystem-mcp-44080293687-1`, commit `943270a194f0a769ff9a5e8605ab38de9562b17e`:

1. C10Eh write watchpoint observed startup zero-fill at PC 007Ah, provisional Japanese fallback at PC 0184h, and export clear at PC 01A1h.
2. The scenario diagnostically wrote C10Eh=01h at the detector return, removed the write watchpoint, and installed the execution breakpoint at 4573h.
3. The breakpoint was reached on the first poll with PC=4573h and HL=45E2h.
4. Step-over executed `CALL 05C8h`; post-step state was PC=4576h, HL=4602h. The trace shows the routine reading source range 45E2h–4601h and writing VDP CRAM.
5. Exactly 32 CRAM writes were observed, addresses 00h–1Fh. Data values were `32 3F 00 00 00 00 00 00 00 00 00 00 00 00 00 00 32 3F 00 00 00 00 00 00 00 00 00 00 00 00 00 00`.

This is direct runtime confirmation of the 4573h/45E2h branch and its CRAM transfer when C10Eh is forced. It does not emulate Japanese hardware electrically and must not be represented as a native Japan-region run. The USA/Europe ROM's unforced export detector still clears C10Eh and skips the branch.
