# Sony HB-F1 BIOS LDIRVM and 128 KiB VRAM Banking

Date: 2026-11-13  
Target: Sony HB-F1 BIOS image restored from checkpoint v15; openMSX 21.0.

## Executive finding

The normal Sony HB-F1 BIOS `LDIRVM` branch is not safe for selecting a VRAM bank above 0 with the 16-bit destination address alone. The BIOS entry at 005Ch dispatches between two paths based on FCAFh and FAFCh:

- Normal branch: `FCAFh < 4` and `(FAFCh & 08h) == 0`; this calls 07F4h, which explicitly writes zero to R#14.
- Alternative branch: `FCAFh >= 4` or `(FAFCh & 08h) != 0`; this calls 06B3h, which derives the R#14 bank from the high destination-address bits (with an additional FAF6h slot adjustment when nonzero).

Therefore, `DE=8000h` selects bank 0 in the normal branch, but can select bank 2 in the alternative branch. The branch condition is part of the transfer contract; the 16-bit address alone is insufficient to predict the result.

**Confidence: high** for the disassembly and the two branch predicates. The alternative path is now runtime-validated in the specific v5 HMMM test context described below; not every FAF6h or slot configuration is validated.

## Primary evidence: BIOS disassembly

BIOS vector at 005Ch:

```asm
005C  C3 80 07       JP 0780h
```

Routine 0780h:

```asm
0780  EB             EX DE,HL          ; HL = VRAM address, DE = source
0781  3A AF FC       LD A,(FCAFh)
0784  FE 04          CP 04h
0786  30 14          JR NC,079Ch
0788  3A FC FA       LD A,(FAFCh)
078B  E6 08          AND 08h
078D  20 0D          JR NZ,079Ch
078F  CD F4 07       CALL 07F4h        ; SETWRT-like helper
0792  1A             LD A,(DE)
0793  D3 98          OUT (98h),A
0795  13             INC DE
0796  0B             DEC BC
0797  79             LD A,C
0798  B0             OR B
0799  20 F7          JR NZ,0792h
079B  C9             RET
```

Helper 07F4h:

```asm
07F4  AF             XOR A
07F5  F3             DI
07F6  D3 99          OUT (99h),A        ; R#14 value = 0
07F8  3E 8E          LD A,8Eh
07FA  D3 99          OUT (99h),A        ; select R#14
07FC  7D             LD A,L            ; VRAM address low
07FD  D3 99          OUT (99h),A
07FF  7C             LD A,H
0800  E6 3F          AND 3Fh
0802  F6 40          OR 40h            ; write mode
0804  D3 99          OUT (99h),A
0806  FB             EI
0807  C9             RET
```

The helper hard-codes R#14=0. It masks the high address byte to six bits and sets write mode, but it does not derive the R#14 bank from the high VRAM address. For `DE=8000h`, the programmed low 14-bit address is therefore 0000h in bank 0.

The alternative branch at 079Ch is selected when `FCAFh >= 4` or bit 3 of `FAFCh` is set. In the earlier diagnostic session, `FCAFh=00h` and `FAFCh=00h`, selecting the normal path through 07F4h. The v5 HMMM test later observed `FCAFh=05h`, `FAFCh=04h`, `FAF6h=00h`, selecting the alternative path.

## Experimental evidence: direct upload

The existing atlas diagnostic ROM was rerun in openMSX 21.0 / Sony_HB-F1:
- ROM SHA-256: `9410d09ce4895bbb1a768366a643550a88ca6ab8d7a732122fd0241c81659211`.
- It bypasses BIOS `LDIRVM`, sets R#14=2 explicitly, sets VRAM address 0000h, and streams 6144 bytes to port 98h.
- It then reads 6144 bytes back from bank 2 into RAM.
- Source and readback are byte-identical, both SHA-256 `d11cd2b167b7b2e74bf5b53bbdb9b49d2e9b18c9f1ca35cf5d531cc6ed61b`.
- openMSX markers: `C200h:C202h = 0A 00 00`.

## Experimental evidence: HMMM after direct upload

A second ROM was derived from that direct-upload/readback ROM. The upload routine at 5F00h was preserved; the post-upload reader at 5E50h was replaced with the corrected cross-page HMMM test.

- Test ROM SHA-256: `1fb5ae368f6e6db2e84525cf4d81ead84159280d13f3c2b2f4c0edbdac061222`.
- HMMM source: R#14=2, address 0004h, SX=8, SY=256.
- HMMM destination: R#14=0, address 1000h, DX=0, DY=32.
- Rectangle: NX=8 dots, NY=8; four bytes per row, 0x80 row stride.
- Source and destination readbacks are identical, 32/32 bytes, SHA-256 `dcc4a290d9a196f883348c46928fcad7ded8c5e1d5d3825e85d44a617cd5b00c`.
- The source bytes equal the expected atlas tile at byte-column 4 (pixel X=8), which is the coordinate implied by SX=8.

This shows that when the atlas is explicitly uploaded to bank 2, the tested HMMM command reads the expected tile and copies it exactly.

## Interpretation

The earlier mismatch was observed in a different test ROM/state and must not be generalized to every LDIRVM call. In the v5 HMMM test, the post-CHGMOD BIOS state selects the alternative bank-aware path, and the 6,144-byte page-1 readback matches the source atlas exactly. The direct-upload path remains the unambiguous reference for explicit bank selection.

The exact provenance of the stale/non-atlas bytes previously observed at bank2:0004h in the older BIOS-loaded test remains unproven. Do not use that old readback as evidence that the atlas was correctly uploaded to bank 2.

## Porting decision

- Do not use this BIOS LDIRVM path for V9938 addresses in banks 1–7 by merely passing a 16-bit address such as 8000h.
- Use the direct VDP backend, explicitly setting R#14 and the 14-bit address before transfer.
- If a BIOS-compatible bulk-transfer wrapper is ever required, it must preserve/set R#14 correctly and must not call a helper that unconditionally resets it to zero.
- Keep the direct-upload path as the reference implementation for banked VRAM transfer regression tests.

## Remaining verification

1. Disassemble and inspect the alternative BIOS path at 079Ch before making claims about all BIOS transfer modes.
2. Build a small explicit test of BIOS LDIRVM into bank 0 versus a direct VDP write into bank 2.
3. Keep physical Sony HB-F1 validation separate from openMSX results.


## Runtime validation of the alternative branch — 2026-11-17

The corrected HMMM atlas test v5 was run under openMSX 21.0 / Sony_HB-F1.
At the end of the run, the BIOS variables were FCAFh=`05h`, FAFCh=`04h`
and FAF6h=`00h`. These values select the alternative branch at 079Ch.

Observed:
- VDP R#14=`02h`;
- physical VRAM page 1, offset 10000h, 6,144-byte readback matched the source atlas;
- 90 HMMM commands executed;
- physical VRAM page 0, offset 00000h, 6,144-byte readback matched the same source atlas.

Source, page-1 and page-0 SHA-256:
`d11cd2b167b7b2e74bf5b53bbdb9b49d2e9b18c9f1ca35cf5d531775cc6ed61b`.

This proves the alternative branch can select bank 2 and transfer the atlas correctly in this exact test context. It does not validate FAF6h-nonzero adjustment or all BIOS states. See [HMMM atlas runtime validation](../../games/PenguinLand/research/HMMM_ATLAS_RUNTIME_VALIDATION_2026-11-17.md).
