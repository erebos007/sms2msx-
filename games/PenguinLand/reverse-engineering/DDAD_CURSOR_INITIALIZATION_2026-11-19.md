# Penguin Land — DDAD cursor initialization and template/service overlap

Date: 2026-11-19
Repository: erebos007/sms2msx-, branch main
ROM: Penguin Land (USA, Europe).sms, 131072 bytes
ROM SHA-256: 4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310

## Scope and method

- Re-read the four mandatory project documents in the required order and the FE dispatch, template-selection and service-chain reports.
- Verified the local ROM hash.
- Disassembled the relevant setup, service, parser and dispatch routines with z88dk 2.5.
- Parsed both selector tables and simulated the exact 585Eh zero-fill plus 535Fh template-copy writes.
- Re-ran the FE dispatch verifier: 17 byte signatures + 3 structural checks + ROM hash = 21 checks, all passing.
- No Gearsystem runtime, physical hardware or GitHub Actions run was used.

## 1. DD00 is hardware-probe output

Code at 01A2h..01CEh probes port F2h and writes the resulting one-bit value to DD00h at 01C6h. DD00 selects the six-record or nine-record service family; it is not safe to assume it is always zero.

The main event initialization path at 50CCh..50D5h calls 5129h, 5142h, 5170h and then 51D2h. Routine 5142h reads DD03h; when bit 7 is set it copies the selected value to DD02h, otherwise it clears DD03h. The actual selector used at a live startup was not captured.

## 2. Selector 81h and the exact copy destinations

Both selector tables map selector 81h to setup routine 52D6h:
- Family A template 5D04h, count 04h.
- Family B template 5CCDh, count 06h.

The 52D6h setup path calls 585Eh, selects one of the two service-pool destinations (DD4Dh or DD0Dh) according to its saved alternate-AF condition, then enters the shared copier at 535Fh. The selector table family itself is selected by DD00h. The live alternate-AF condition was not captured here, so both destination cases are simulated independently rather than asserted from a runtime trace.

The copier performs, per entry:
1. LDIR copies 9 template bytes.
2. Five bytes are written: 20 01 00 00 00.
3. DE advances by 12h and then one additional INC DE.

The net destination stride is 21h, confirmed by instructions 536Bh..538Eh.

### Family A layout

The four entries from 5D04h are copied to DD4D, DD6E, DD8F and DDB0. The service loop uses DD4D, DD6D, DD8D, DDAD, DDCD and DDED at 20h stride.

Therefore DDAD+03/+04 is DDB0/DDB1. After this copy, those bytes are 80 E0, giving the little-endian word E080. DDAD..DDAF remain zero after the 585Eh clear and this copy; its active bit 7 is therefore clear in this simulated state.

### Family B layout

The six entries from 5CCDh are copied to DD0D, DD2E, DD4F, DD70, DD91 and DDB2. The nine-record service loop uses DD0D, DD2D, DD4D, DD6D, DD8D, DDAD, DDCD, DDED and DE0D.

Again DDAD+03/+04 is DDB0/DDB1, but these bytes lie in the zero-filled gap immediately before the last copied entry at DDB2. The cursor word remains 0000h and DDAD+00 remains inactive.

## 3. Interpretation of the 21h/20h discrepancy

The copied template entries do not align one-to-one with the service records after the first entry. Their offset increases by one byte per entry. In the family-A selector-81 layout, the final template entry starts exactly at DDAD+03; in family B, those cursor bytes fall in a zero-filled gap.

This is a concrete structural relationship, not proof that the template entries and service records are the same structure. It may be an intentional overlay, staging layout, or partial initialization completed by later code. The family-dependent result prevents treating every template +03/+04 field as the live service cursor.

## 4. DDAD field writers and activation status

Direct ROM references to DDADh found by full disassembly:
- 520Ah: LD (DDADh),A after XOR A; clears the byte.
- 52EEh and 5305h: LD HL,DDADh followed by SET 2,(HL).
- 579Bh and 57DAh: LD HL,DDADh followed by RES 2,(HL).

No direct absolute reference to DDB0h or DDB1h was found. The template copier writes them dynamically through DE.

The only IX-indexed writes to offsets +03h/+04h found across the ROM are:
~~~z80
55DF  LD (IX+03h),E
55E2  LD (IX+04h),D
~~~

The parser entries read those same fields:
~~~z80
53BE  LD E,(IX+03h)   ; DD00!=0 parser
53C1  LD D,(IX+04h)
58CD  LD E,(IX+03h)   ; DD00=0 parser
58D0  LD D,(IX+04h)
~~~

Setup 52EBh can set bit 2 in DDADh (and DD8Dh), but does not set bit 7. Selector 96h at 51FFh clears DDADh. The F2 handler has paths that reset bit 2.

A bounded scan found no SET 7,(IX+00h), SET 7,(HL), or other IX-indexed write to +00h that sets a nonzero value. This does not prove that no indirect/computed writer exists. Both simulated selector-81 layouts leave bit 7 of DDADh clear, while the service loop calls 58A4h/5396h only when bit 7 is set.

## 5. Conclusions

High confidence:
- DD00h is written by a hardware probe at 01C6h and selects the service-pool family.
- Selector 81h maps to setup 52D6h; its copy path chooses DD4Dh or DD0Dh according to the saved setup condition.
- The copier advances by 21h; service loops advance by 20h.
- In the family-A selector-81 simulation, DDAD+03/+04 becomes E080h; in family B it remains 0000h.
- DDAD+00 remains inactive (bit 7 clear) in both simulations.
- Parser cursor persistence is performed by 55DFh/55E2h.

Medium-confidence inference:
- The 21h template stride may intentionally stage or overlay data used by the 20h service records. The family-A alignment of the final template entry with DDAD+03 is suggestive, but the family-B zero-gap result prevents a general claim.

Unresolved:
- Which selector is actually used during live startup or transitions.
- Whether E080h is a live RAM stream pointer and what exists at its mirrored RAM location.
- What code sets bit 7 of DDADh, if any, and whether this special record becomes active during normal gameplay.
- Whether DDADh is initialized through another dynamic pointer/copy path after selector-81 setup.

## 6. Next discriminating test

A targeted Gearsystem trace should capture, from clean game start through the first selector transition:
- Execution breakpoints at 51D2h, 52D6h, 535Fh, 58A4h, 58CDh, 5396h, 53BEh and 55DFh.
- Memory write breakpoints for DDADh, DDB0h and DDB1h.
- Snapshots of DD00h, DD02h, DD03h, DDADh..DDB5h, IX, DE and bytes at E080h (plus mirrored C080h if exposed).

First decision: does DDADh ever become active (bit 7 set)? If not, stop treating its FE parser as a live path for that scenario. If it does, the write trace should identify the activation instruction and cursor provenance. Do not infer a live FE event from unrelated raw-ROM FEh bytes.

## 7. DevLab recovery status

The local working area has the pinned binaries and archives, but no Git checkout; the repository source tree and complete local validation inputs are absent.

- z88dk 2.5 archive hash verified; zcc and z80asm are present. ZCCCFG must point to lib/config. zcc +msx -specs succeeds.
- Smoke compile succeeded. Output SHA-256: 3f7655ace225a6940bdcfc4a5eb0ad916229c24f691250b658e66d2e3f1e486e.
- openMSX 22.0 has no unresolved shared libraries. C-BIOS_MSX2 startup with a disposable 16 KiB test ROM under Xvfb exited successfully; only headless ALSA/SDL audio warnings were emitted.
- Gearsystem 3.9.25 executable is present but cannot start because libSDL3.so.0 is missing. The official zip contains the executable, controller database, shaders and MCP hardware resources, but no SDL3 runtime.
- The current main doctor.sh only checks executable presence and suppresses the Gearsystem version command failure; it incorrectly reports PASS. A local patch now tests zcc +msx -specs, z88dk-z80asm -h, Gearsystem shared-library resolution, --version and --help. It correctly exits 1 on the missing SDL3 dependency. Patch SHA-256: 68e994e5794b7fc66453b32aac5c99409d1084020c49323b281341e9e5585bc0.
- bison, flex and libmodern-perl are already installed at the expected versions.
- Full devlab/validate-local.sh was not run because there is no repository checkout, tests, active scenario files or .gitignore in the local working area. Do not claim full DevLab validation.

## Reproduction artifacts

- tools/analyze_ddad_cursor_layout.py — portable static simulator; SHA-256 6ec6e28f24e2e47f9350dfc38509e8dec90353164532824db77dbdb8b0b34c5e.
- tools/verify_fe_dispatch_chain.py — reconstructed from current main; SHA-256 69e3be1ec490790697b4fd44c570e40b248e864b9b00f56e01470f425c6a4ce4.
- Generated layout JSON SHA-256: 80dfc4ebc571f7603e70680cf8896080c616d5e452369cf4477b1cce26d4edde.
- Generated FE verifier JSON SHA-256: aa61a9270e803b46111f0affe63dca247d7cd06e7ddecf9300b5fd36bf21e0da.
