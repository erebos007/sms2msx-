# V9938 HMMM atlas runtime validation — 2026-11-17

## Scope

This report records the runtime validation of the isolated 90-pattern HMMM atlas test. It supersedes the older statement that HMMM atlas test v2 had never been executed, but it does not change the separate 55-band streaming validation status.

The original v2 ROM was executed first and did not complete. The later v5 ROM was then executed successfully on both the normative generic MSX2 profile and the secondary Sony HB-F1 profile.

## Pinned inputs

| Item | SHA-256 |
|---|---|
| openMSX 21.0 Linux x86-64 archive | `53cc1e9dc3a97b0ff56d1a1572b3ffdbba4fcaee3eb78c4391b9b1443f92284a` |
| HMMM test v2 ROM | `063bae0212ad02b50be950558406e389b17475ba6e5eb0b423ec9ca1bda86ce8` |
| HMMM test v5 ROM | `ffaf3fbc9312cbb8d215117cd3900e56ef4cabeedb1b073040c29f62d1c5bd73` |
| 6,144-byte source atlas | `d11cd2b167b7b2e74bf5b53bbdb9b49d2e9b18c9f1ca35cf5d531775cc6ed61b` |

The v2 archive SHA-256 is `bb99cafaebbb059fcf2e7f5a75235a88f3995088909c1e51e380bea9a556a2e2`. The v5 archive SHA-256 is `a19f4019d758d930906994a2815bf8f6e772ea9cacb0f7990bade8df0e9541dd`.

## Runtime profiles

| Profile | Main RAM | VDP | VRAM | Result |
|---|---:|---|---:|---|
| `C-BIOS_MSX2_64K` | 64 KiB | V9938 | 128 KiB | PASS |
| `Sony_HB-F1` | 64 KiB | V9938 | 128 KiB | PASS |

Both runs used openMSX 21.0 under Xvfb. The generic machine XML is the project's `tests/openmsx/machines/C-BIOS_MSX2_64K.xml`. The Sony machine used the project's `Sony_HB-F1.xml` and user-provided firmware ROMs. This is emulator evidence only.

## v2 runtime result — incomplete

The v2 ROM was loaded in Sony HB-F1 and the machine was explicitly reset after cartridge insertion so that page 1/page 2 selected cartridge slot 1.

Observed:
- only 16 `HMMM-IMP` commands appeared in the openMSX VDP command trace;
- R#1 remained `20h` (display disabled);
- the screen remained blank;
- no final display activation was observed.

This is a failed/incomplete runtime experiment, not an HMMM PASS. The final status read showed S#2=`0Ch` (CE=0), but that alone does not establish why execution stopped after the sixteenth traced command. Do not infer a unique root cause from this run.

## v5 runtime result — PASS

The v5 test is based on the instrumented v4 test and retains the 90-command HMMM copy. Its important changes include:
- explicit stage marker at C200h;
- remaining-command counter at C201h:C202h;
- DI after BIOS routines that may re-enable interrupts;
- direct VDP writes for R#8, R#9 and R#23 instead of BIOS WRTVDP;
- final display activation by directly updating the R#1 shadow at F3E0h and VDP R#1, clearing IE0 and setting BLK;
- DI/HALT after completion.

### Measured final state — both profiles

| Observation | Value |
|---|---:|
| HMMM commands in native `vdpcmdtrace` output | 90 |
| C200h final stage marker | `0Ah` |
| C201h:C202h remaining commands | `0000h` |
| VDP R#1 | `40h` |
| VDP R#14 | `02h` |
| VDP R#15 | `02h` |
| VDP S#2 | `0Ch` (CE bit 0 clear) |

The openMSX diagnostic message `DI; HALT detected` is expected: the ROM deliberately enters a DI/HALT idle loop after writing its final marker. It is not a hang in this v5 test.

### VRAM readback

After completion, the 6,144-byte physical VRAM regions at page 0 offset 00000h and page 1 offset 10000h were read independently.

| Profile | Region | Bytes | SHA-256 |
|---|---|---:|---|
| C-BIOS MSX2 64K | page 0 | 6,144 | `d11cd2b167b7b2e74bf5b53bbdb9b49d2e9b18c9f1ca35cf5d531775cc6ed61b` |
| C-BIOS MSX2 64K | page 1 | 6,144 | `d11cd2b167b7b2e74bf5b53bbdb9b49d2e9b18c9f1ca35cf5d531775cc6ed61b` |
| Sony HB-F1 | page 0 | 6,144 | `d11cd2b167b7b2e74bf5b53bbdb9b49d2e9b18c9f1ca35cf5d531775cc6ed61b` |
| Sony HB-F1 | page 1 | 6,144 | `d11cd2b167b7b2e74bf5b53bbdb9b49d2e9b18c9f1ca35cf5d531775cc6ed61b` |

All four readbacks are byte-identical to the source atlas. This independently verifies the atlas upload to page 1 and the HMMM-produced destination in page 0.

### Sony HB-F1 LDIRVM branch observation

At the end of the v5 run, the Sony BIOS variables read:
- FCAFh=`05h`
- FAFCh=`04h`
- FAF6h=`00h`
- BIOS R#1 shadow F3E0h=`40h`

The documented dispatch at 0780h selects the alternative LDIRVM branch at 079Ch when FCAFh >= 4 or FAFCh bit 3 is set. The observed FCAFh value therefore selects that alternative branch. R#14=`02h` was observed after the test, and the page-1 readback matches the source atlas. The subsequent HMMM operations copy the page-1 atlas to page 0 byte-for-byte.

This is runtime evidence that the bank-aware alternative LDIRVM path works in this tested Sony HB-F1 execution context. It does not validate the separate FAF6h-nonzero slot-adjustment case or every possible BIOS state. The normal branch through 07F4h still explicitly writes R#14=0. Keep the direct VDP backend as the deterministic production path unless the BIOS state and branch selection are deliberately controlled.

## Evidence bundle

The reproducibility bundle is stored in the user Library:

`/SMS2MSX/PenguinLand/Runtime/HMMM_atlas_runtime_validation_2026-11-17.zip`

It contains the v2/v5 test ROMs, v5 source and manifest, native VDP traces, screenshots, physical VRAM page readbacks and validation metadata.

## Limitations

- openMSX 21.0 only; this experiment has not yet been repeated in the CI-pinned openMSX 22.0 runtime.
- No physical MSX2 or Sony HB-F1 hardware test has been performed.
- The v5 test validates the isolated 90-pattern atlas copy, not the 55-band streaming scheduler, full level renderer, sprites, or game timing.
- The v2 partial run remains a failed experiment; v5 is the corrected validated test artifact.


## Tool-version qualification and required retest

**Correction to the validation environment:** this v2/v5 experiment was executed with openMSX 21.0, as recorded in the pinned-input table and runtime section. That was not the project's current normative toolchain. Since 2026-11-14, SMS2MSX has pinned openMSX **22.0** in `environment/manifest.json`, `environment/install-openmsx.sh`, and `tools/env.sh`; both the Toolchain CI and openMSX Diagnostics workflows install/cache `.tools/openmsx-22.0`. The project status also records successful openMSX 22.0 diagnostics on both the generic MSX2 reference profile and Sony HB-F1.

Therefore, retain the results above as valid **openMSX 21.0 exploratory evidence**, but do not treat them as the final regression result for the current pinned environment. The isolated HMMM atlas v5 ROM must be rerun under openMSX 22.0 on both profiles, with the same 90-command trace and full 6,144-byte page-0/page-1 readbacks and hashes. Until that run is captured, the status is: v5 PASS on 21.0; 22.0 parity **pending**; physical hardware **not tested**.
