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
