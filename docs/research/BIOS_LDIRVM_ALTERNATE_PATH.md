# Sony HB-F1 BIOS LDIRVM — Alternative Bank-Aware Path (Static Analysis)

Date: 2026-11-13  
BIOS image: `hb-f1_basic-bios2.rom`  
SHA-256: `0c672d86ead61a97f49a583b88b7c1905da120645cd44f0c9f2baf4f4631e0b1`

## Scope

This note analyzes the alternative branch of the Sony HB-F1 BIOS LDIRVM routine at 079Ch. This is a static disassembly finding; the branch has not yet been forced and functionally tested.

## Dispatch from LDIRVM

The BIOS vector at 005Ch jumps to 0780h. The entry tests:

```asm
0780  EX DE,HL
0781  LD A,(FCAFh)
0784  CP 04h
0786  JR NC,079Ch
0788  LD A,(FAFCh)
078B  AND 08h
078D  JR NZ,079Ch
078F  CALL 07F4h
...
```

The normal path is taken when `FCAFh < 4` and bit 3 of `FAFCh` is clear. The alternative path is selected when `FCAFh >= 4` or `FAFCh & 08h != 0`.

For the observed standard HB-F1 runtime values `FCAFh=00h` and `FAFCh=00h`, the normal path is selected. That path calls 07F4h, which hard-codes R#14=0. See [the main LDIRVM banking analysis](BIOS_LDIRVM_VRAM_BANKING.md).

## Alternative path at 079Ch

Disassembly:

```asm
079C  CALL 06B3h
079F  CALL 0687h
07A2  LD C,98h
07A4  OTIR
07A6  DEC A
07A7  JR NZ,07A4h
07A9  EX DE,HL
07AA  RET
```

### 06B3h — set VRAM write pointer

Relevant disassembly:

```asm
06B3  PUSH BC
06B4  PUSH DE
06B5  PUSH HL
06B6  LD A,(FAF6h)
06B9  AND A
06BA  LD D,A
06BB  CALL NZ,068Fh
06BE  LD A,H
06BF  AND 3Fh
06C1  OR 40h
06C3  JR 06D3h
...
06D3  PUSH AF
06D4  LD A,H
06D5  AND C0h
06D7  OR D
06D8  RLCA
06D9  RLCA
06DA  DI
06DB  OUT (99h),A
06DD  LD A,8Eh
06DF  OUT (99h),A
06E1  LD A,L
06E2  OUT (99h),A
06E4  POP AF
06E5  EI
06E6  OUT (99h),A
...
06EB  RET
```

Unlike 07F4h, this helper does not force R#14 to zero. It derives the high VRAM bank value from the top two bits of H, combines that with D, rotates the result into R#14's low bits, and writes the low and high VRAM address bytes.

When `FAF6h=0`, D is zero and the R#14 value is derived directly from `H & C0h`. For a 16-bit destination address of 8000h, the derived R#14 value is 02h. When FAF6h is nonzero, the helper first calls 068Fh to adjust the slot/bank contribution; that case requires separate analysis.

### 0687h — transfer count preparation

```asm
0687  EX DE,HL
0688  LD A,C
0689  OR A
068A  LD A,B
068B  LD B,C
068C  RET Z
068D  INC A
068E  RET
```

This prepares the byte count for the subsequent OTIR loop. A zero low byte uses Z80's B=0 convention for a 256-byte OTIR block; a nonzero low byte is transferred first, followed by the required 256-byte blocks.

## Interpretation

**High-confidence static finding:** the alternative branch uses a bank-aware pointer setup, unlike the normal 07F4h helper that always writes R#14=0. With FAF6h=0, a destination address in the 8000h range produces R#14=2.

**Not yet established:** whether the alternative branch is intended to support all 128 KiB VRAM layouts on the HB-F1, how the FAF6h slot adjustment behaves, and whether the branch can safely be selected by changing FCAFh or FAFCh at runtime.

Do not patch system variables or rely on this branch in production until a controlled runtime test establishes the semantics and side effects.

## Next experiment

Build a disposable ROM2 diagnostic that:
1. Saves the original FCAFh, FAFCh, and FAF6h values.
2. Records their values and the VDP register state.
3. Exercises the alternate path only in an isolated test environment.
4. Uses distinct signatures in VRAM banks 0 and 2 to verify the transfer destination.
5. Restores all modified system variables before returning to the normal BIOS environment.

The standard HB-F1 LDIRVM path remains unsuitable for selecting bank 2 by passing DE=8000h alone.


## Runtime validation — 2026-11-17

The alternative branch has now been exercised indirectly but functionally by
the v5 HMMM atlas test ROM under openMSX 21.0 / Sony_HB-F1.

The test sequence performs `CHGMOD 5`, disables the display, then calls
BIOS LDIRVM with `DE=8000h` to upload the 6,144-byte atlas to logical page 1.
After the run, the observed Sony BIOS variables were:

- FCAFh = `05h`
- FAFCh = `04h`
- FAF6h = `00h`
- BIOS R#1 shadow F3E0h = `40h`

FCAFh >= 4 selects the alternative branch at 079Ch. The observed VDP R#14
was `02h`, consistent with 06B3h deriving the bank from the high address
bits of DE=8000h. The physical VRAM page-1 readback (offset 10000h, 6,144
bytes) matched the source atlas exactly:

`d11cd2b167b7b2e74bf5b53bbdb9b49d2e9b18c9f1ca35cf5d531775cc6ed61b`.

The test then executed 90 HMMM commands from page 1 to page 0. The physical
page-0 readback (offset 00000h, 6,144 bytes) had the same SHA-256, proving
that the source upload and the cross-page HMMM destination both contain the
expected atlas.

This is a functional PASS for the alternative LDIRVM branch in this specific
HB-F1 execution context. It does not test the FAF6h-nonzero adjustment path,
nor does it establish that the branch is selected in every BIOS mode or
machine. The normal branch through 07F4h remains non-bank-aware and still
forces R#14=0.

The generic C-BIOS MSX2 64K profile also passed the v5 HMMM test, but that is
not evidence about the Sony BIOS branch.

Reproduction details, ROM hashes, traces, screenshots and VRAM readbacks:
[HMMM atlas runtime validation](../../games/PenguinLand/research/HMMM_ATLAS_RUNTIME_VALIDATION_2026-11-17.md).

