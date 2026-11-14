# Generic MSX2 reference profile validation — 2026-11-14

## Scope

This validation establishes the first functional openMSX CI baseline for the project's normative emulator profile:

- Main RAM: 64 KiB
- VDP: Yamaha V9938
- VRAM: 128 KiB
- BIOS: upstream C-BIOS MSX2 ROM set, staged from the pinned openMSX 22.0 distribution
- Machine definition: `tests/openmsx/machines/C-BIOS_MSX2_64K.xml`
- Toolchain: z88dk 2.5
- Emulator: openMSX 22.0
- Source commit: `3770283794c15fba5d023492d10a63923ae61822`

This is a custom project reference profile, not a claim that every commercial MSX2 has identical slot topology. It is the repeatable generic baseline for common VDP and memory tests. Sony HB-F1 remains a separate OEM compatibility profile.

## CI evidence

- ROM Build run #23: `43621816768` — **success**
- openMSX Diagnostics run #24: `43622335641` — **success**
- Generic profile job: `132530566229` — **success**
- Sony HB-F1 page-3 job: `132530566007` — **success**
- Generic evidence artifact: `sms2msx-msx2-reference-profile-24`, artifact ID `14124343156`
- Sony diagnostic artifact: `sms2msx-openmsx-diagnostic-24`, artifact ID `14123829855`

The generic job validated the declared hardware profile, verified all three C-BIOS ROM SHA-1 values, booted the custom machine definition, loaded the ROM2 cartridge, and ran both functional VDP probes.

## Generic profile results

### Boot and ROM2 loading — PASS

The profile guard confirmed V9938, 128 KiB VRAM and 64 KiB main RAM. The staged C-BIOS ROMs matched the upstream SHA-1 values:

- Main BIOS: `f929bd1d720b0ef7092c9add8accd0d56fc9c8a3`
- Logo ROM: `d4e5b98ce23573669fb44447582d656e390791c0`
- Sub-ROM: `2fcb40413e7d373f0f2dbdc815ce18746ddf3684`

openMSX 22.0 booted `C-BIOS_MSX2_64K` and accepted the ROM2 cartridge.

### SCREEN 5 CPU addressing and HMMM — PASS

- CPU-side VRAM readback: `31425364758697a8`
- HMMM destination readback: `31425364758697a8`
- All eight test signatures matched.
- Result-block SHA-256: `a68751f0a905b31bb20224a51e66267ff746a6e5eac0942df9bb7ba39df01645`

The probe exercises SCREEN 5 byte-coordinate addressing and 1-byte HMMM copies from page 1/Y=256 to page 0/Y=32 at X coordinates 0, 2, 4, 6, 8, 10, 240 and 248.

### VRAM bank isolation — PASS

- R#8.VR = 1.
- Bank 0, offset 0100h readback: `1011121314151617`
- Bank 2, offset 0100h (linear address 8100h) readback: `8081828384858687`
- Both signatures remained independent and exact.
- Result-block SHA-256: `9855649ad46850054b8a1d1f588e04e90bd5c42a26d4b9f208a69e48b5217ea7`

## Sony HB-F1 compatibility result

The same Diagnostics run #24 also passed the Sony-specific page-3 RAM remap probe under openMSX 22.0:

- RSLREG after remap: `F4h`
- SLTTBL primary-slot-3 shadow at FCC8h: `F0h`
- Page 3 mapped to primary 3, secondary 3.
- Verified data pattern: `13273b4d5f617589`
- Inverse pattern: `ecd8c4b2a09e8a76`
- Result-block SHA-256: `434240033d0572cbd7ed0274710dd88a570ff2d7f403de726767cd8128317f4c`


## Interpretation and limits

**Established:** the generic reference profile boots; the V9938 SCREEN 5 CPU read/write path, HMMM copy path and VRAM bank selection work in this openMSX configuration. The independent Sony OEM page-3 remap diagnostic also passes.

**Not established:** physical hardware compatibility, all possible MSX2 slot layouts, complete BIOS compatibility, the 55-band Penguin Land runtime, ring-buffer streaming, frame-time budget, audio/input behavior or performance on real machines.

The Philips NMS 8250 is not part of this immediate validation sequence. Its compatibility profile can be added later, after the generic and Sony baselines are stable.

## Reproduction

From the repository root with the pinned toolchain installed:

```sh
sh tools/validate-toolchain.sh
sh tools/run-msx2-reference-profile.sh build/toolchain-smoke/msx2-smoke.rom
sh tools/run-msx2-reference-vdp-probes.sh build/toolchain-smoke
```

The CI workflow is the authoritative end-to-end execution path because it stages the ROM artifact from the matching ROM Build run and runs the diagnostics in a clean Ubuntu 24.04 environment.

Raw logs and binary captures are retained in the GitHub Actions artifacts listed above (30-day retention).


## Generic BIOS slot discovery and page-2 stack mapping — PASS

Added in source commit `922035d0e6a869603849fbbc33f71683941870b6`, ROM Build #25 (`43622854418`), Diagnostics #26 (`43622923232`).

- Job: `132532359094` — success.
- Machine: `C-BIOS_MSX2_64K`, openMSX 22.0.
- The diagnostic derives the active page-3 slot from BIOS `RSLREG` (`0138h`), `EXPTBL` (`FCC1h`), and `SLTTBL` (`FCC5h`); it does not encode a manufacturer-specific slot ID.
- Detected page-3 RAM slot: `8Bh` = expanded primary slot 3, secondary slot 2.
- `EXPTBL[3]=80h`; `SLTTBL[3]=A0h`.
- Initial page-2 slot ID: `01h`.
- Page 2 was remapped to `8Bh` with BIOS `ENASLT` (`0024h`), only because its initial slot differed from the detected page-3 RAM slot.
- After mapping, both page 2 and page 3 resolve to `8Bh`; stack relocated to `BFF0h`.
- The page-3 write/read/restore test and the published pattern/inverse signatures both passed.
- Result-block SHA-256: `ec7cd6164198e15bff53c1598e04489f86f4c145c1cf613adf4aaeccad2ee738`.
- Evidence artifact: `sms2msx-msx2-reference-profile-26`, ID `14125101904`.

### Scope limitation

This diagnostic uses the BIOS-selected current page-3 slot as its RAM candidate and verifies it by a reversible write/read test. It does not enumerate arbitrary slots to discover RAM if the BIOS has not already mapped RAM into page 3. That is sufficient for the current C-BIOS reference profile and keeps the probe from writing to unrelated slots or memory-mapped devices.

References for the BIOS slot tables and cartridge-side RAM discovery conventions:
- https://www.msx.org/wiki/System_variables%2C_code_%26_hooks_in_RAM_after_boot
- https://direct.msx.org/wiki/Develop_a_program_in_cartridge_ROM
- https://map.grauw.nl/resources/msxsystemvars.php


## Cross-profile attempt on Sony HB-F1 — not validated

Diagnostics #28 (`43623212689`), Sony job `132533265673`, attempted to run the same generic page-3 RAM probe on `Sony_HB-F1`. The runner failed because the captured block at C000h began with `00h`, not the expected `A5h` marker. The dedicated Sony page-3 remap step was consequently skipped in that run.

This capture does **not** establish which slot was selected or why the marker was absent. The simplest working hypothesis is that the generic probe's assumption (the BIOS-selected current page-3 slot is a writable RAM candidate) does not hold for this Sony startup state, but that remains unproven from this capture alone.

The generic probe has therefore been removed from the Sony CI job. The supported matrix remains:
- C-BIOS generic reference profile: generic RAM probe and VDP probes.
- Sony HB-F1: dedicated OEM page-3 remap probe, which passed in Diagnostics #26 (`43622923232`) and earlier run #24 (`43622335641`).

If the common runtime must discover RAM on machines whose initial page-3 mapping is not already writable RAM, implement a separate, reversible RDSLT/WRSLT slot-search routine and validate it independently before integrating it into runtime code. Do not interpret the failed Sony attempt as a successful generic RAM discovery test.


## Clean matrix rerun after removing the unsupported Sony cross-probe — PASS

ROM Build #28 (`43623508863`) and Diagnostics #29 (`43623575079`) completed successfully on 2026-11-14.

- Generic profile job `132534387431`: **success**.
- Sony HB-F1 dedicated OEM job `132534387189`: **success**.
- Generic profile artifact `sms2msx-msx2-reference-profile-29`, ID `14125013522`.
- Sony diagnostic artifact `sms2msx-openmsx-diagnostic-29`, ID `14125103075`.

The generic job again passed boot, SCREEN 5/HMMM, VRAM bank isolation and the BIOS-table-based page-3 RAM candidate probe (slot `8Bh`, page 2 initial slot `01h`, page 2 mapped to `8Bh`, SHA-256 `ec7cd6164198e15bff53c1598e04489f86f4c145c1cf613adf4aaeccad2ee738`).

The Sony job passed the existing dedicated OEM page-3 remap diagnostic (slot 3.3, SHA-256 `434240033d0572cbd7ed0274710dd88a570ff2d7f403de726767cd8128317f4c`). The experimental generic-probe-on-Sony step from Diagnostics #28 was removed; that failed attempt remains documented above as a scope limitation, not a current CI regression.
