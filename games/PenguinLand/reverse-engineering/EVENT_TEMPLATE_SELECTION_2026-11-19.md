# Penguin Land — event template selection and record initialization (2026-11-19)

## Provenance

- ROM: Penguin Land (USA/Europe), 131,072 bytes.
- SHA-256: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- Method: local byte-level inspection of the original ROM.
- No emulator, hardware or GitHub Actions run was performed.

## 1. Selector and paired tables

The selector routine begins at `51D2h` (the two bytes at `51D0h..51D1h` are `D9 C9`, i.e. unrelated RETN/RET instructions). It reads `DD02h`, accepts values in the range `81h..96h` (`97h` is exclusive), subtracts `81h`, and uses the result as a zero-based index. `DD00h` selects one of two table families:

- family A base: `522Ah`
- family B base: `5280h`

Each family is a pair of parallel word tables. The first table contains a template pointer; the second table begins at base + `2Ah` and contains a setup-routine pointer for the same selector index. The routine loads the template pointer into BC, computes the corresponding second-table slot, loads that word into HL and jumps through HL.

This paired-table interpretation is supported by the exact instruction sequence at `51D2h..51FEh`:

```z80
D6 81       SUB 81h
F8          RET M
4F          LD C,A
06 00       LD B,0
21 2A 52    LD HL,522Ah
3A 00 DD    LD A,(DD00h)
B7          OR A
28 03       JR Z,+3
21 80 52    LD HL,5280h
09          ADD HL,BC
09          ADD HL,BC
4E          LD C,(HL)
23          INC HL
46          LD B,(HL)       ; BC = template pointer
11 29 00    LD DE,0029h
19          ADD HL,DE       ; HL was incremented: parallel table base +2Ah
7E          LD A,(HL)
23          INC HL
66          LD H,(HL)
6F          LD L,A          ; HL = setup routine
E9          JP (HL)
```

The two pointer tables therefore must not be interpreted as one flat pointer list. The selector chooses both a ROM template and a setup routine.

## 1A. Runtime selector caller

The selector is not only a one-time startup initializer. A runtime gate begins at `569Ah` and ends with a jump at `56A3h`:

```z80
569A 3A 01 DD    LD A,(DD01h)
569D B7          OR A
569E C8          RET Z
569F 1A          LD A,(DE)
56A0 32 02 DD    LD (DD02h),A
56A3 C3 D2 51    JP 51D2h
```

When `DD01h` is nonzero, the byte at the current DE stream position becomes the `DD02h` selector and execution enters the paired-table lookup. This proves that template selection can be driven by a runtime event/script byte, not just by static startup configuration. The gate does not increment DE before jumping; the selected setup/copy path must therefore be examined together with the stream producer/consumer before assigning ownership of the cursor.

The gate is reached through the event dispatcher, not through a direct CALL/JP reference. The dispatcher at `5649h` subtracts `F0h`, doubles the resulting index and reads a handler pointer from the table at `5663h`. The word at `567Fh` (slot 14, because `567Fh - 5663h = 1Ch)) is `569Ah`. Therefore **event code `FEh` dispatches to the runtime gate at `569Ah`**. This explains why a direct CALL/JP scan found no reference to the gate.

A raw-ROM reference scan adds two constraints:
- `3A 01 DD` (absolute `LD A,(DD01h)`) occurs only at `569Ah`. No absolute store opcode to `DD01h` was found (`32/22/ED43/ED53/ED73` forms).
- No direct absolute `CALL` or `JP` operand targets `569Ah` or `569Fh`. The gate's entry mechanism and any indirect/indexed writer of `DD01h` remain unresolved.

These negative scans are bounded evidence, not proof that `DD01h` is never written: indexed stores, block copies, stack writes or computed control flow remain possible.

The main event initialization path also calls `51D2h` directly from `50D5h`, after the preceding setup calls at `5129h`, `5142h` and `5170h`.

## 2. Shared template-copy entry

Several setup paths converge on `535Fh`. Its opening instructions are:

```z80
08          EX AF,AF'
60          LD H,B
69          LD L,C          ; HL = template pointer from BC
46          LD B,(HL)       ; record count
23          INC HL          ; first record
C5          PUSH BC
E5          PUSH HL
DD E1       POP IX
01 09 00    LD BC,0009h
ED B0       LDIR            ; copy nine bytes
```

The byte at the template pointer is thus a count, followed by records of nine bytes each. The template source pointer is supplied by the first table; the destination DE is selected by the paired setup routine.

The shared tail writes five additional bytes after each nine-byte copy. It then advances DE by a further `12h` and executes one final `INC DE`, producing a net destination stride of `21h`. The conditional helpers are `54E3h` (NZ) and `5A4Ch` (Z). Their complete code does not modify DE: `54E3h` reads IX+01/+07/+08 and writes ports F0/F1; `5A4Ch` reads IX+08/+01 and writes port 7F.

## 3. Example template at 5D04h

The first pointer in family A is `5D04h`. Its bytes are:

```text
5D04: 04
5D05: 80 80 02 B3 4B F0 01 05 02
5D0E: 80 A0 02 49 4C F0 00 02 03
5D17: 80 C0 02 E5 4C F0 00 05 04
5D20: 80 E0 02 7F 5B 00 00 00 00
```

The count byte is `04h`; the following data divides exactly into four nine-byte records. Their offsets within each record are:

| Offset | Record 0 | Record 1 | Record 2 | Record 3 |
|---|---:|---:|---:|---:|
| +00 | 80 | 80 | 80 | 80 |
| +01 | 80 | A0 | C0 | E0 |
| +02 | 02 | 02 | 02 | 02 |
| +03/+04 | 4BB3 | 4C49 | 4CE5 | 5B7F |
| +05 | F0 | F0 | F0 | 00 |
| +06 | 01 | 00 | 00 | 00 |
| +07 | 05 | 02 | 05 | 00 |
| +08 | 02 | 03 | 04 | 00 |

The +03/+04 little-endian words are initial stream cursors, consistent with the independent finding that `58CDh` consumes and advances the mutable cursor at record +03/+04. The +01 values are distinct selectors (80/A0/C0/E0); their exact hardware/VDP semantics remain to be established.

The first byte `80h` in each record is consistent with the active-bit test in the service loops. This is a byte-level structural observation, not yet a complete semantic interpretation of all nine fields.

## 4. A second template family

The first pointer in family B is `5CCDh`. It begins:

```text
5CCD: 06
5CCE: 80 10 02 B3 4B 03 01 30 04
5CD7: 80 11 02 49 4C F7 00 E0 05
5CE0: 80 12 02 E5 4C 03 00 50 06
5CE9: 80 13 02 B1 4B 03 00 40 08
5CF2: 80 14 02 B2 4B 03 00 40 09
5CFB: 80 00 02 7F 5B 00 00 00 0F
```

This second family also uses nine-byte records: the count is `06h`, followed by six entries. Its fields differ from the `5D04h` family (for example, +01 values are `10h..14h` then `00h`, and +05 values are `03h/ F7h/03h/03h/03h/00h`). The common copy entry's nine-byte LDIR therefore applies to both families. The six-entry family is not a different record width; it is a different template configuration.

## 5. Destination selection

The setup-routine pointers in the parallel tables include `52D6h`, `52EBh`, `52F4h` and `530Bh`. These routines select destination bases and flags before converging on the common template-copy path. The path at `52D6h` selects `DD4Dh` or `DD0Dh` according to the state returned by `585Eh`; other setup routines explicitly select bases such as `DDADh`, `DD8Dh`, `DD6Dh` and `DD8Dh` and manipulate flag bits on those records.

Consequently, the selected template pointer alone does not identify the destination pool. The paired setup routine is part of the configuration.

## 6. Conclusions and open work

**High confidence**
- `DD02h` selects an index in `81h..96h` (97h is the exclusive upper bound); `DD00h` selects one of two paired pointer-table families.
- Runtime gate `569Ah..56A5h` reads `(DE)` into `DD02h` when `DD01h` is nonzero, then jumps to the selector at `51D2h`.
- Each selector maps to both a ROM template pointer and a setup-routine pointer.
- `535Fh` is a shared template-copy entry. It reads a count byte, copies nine bytes, writes five additional bytes, then advances DE by a net `21h` bytes per iteration.
- `5D04h` is a four-record template whose +03/+04 words are `4BB3h`, `4C49h`, `4CE5h`, `5B7Fh`.
- `5D04h` record +01 values are `80h/A0h/C0h/E0h`; +05 is `F0h).

**Still open**
- Exact selector (+01) semantics and interpretation of the six-entry `5CCDh` family fields.
- How the `21h`-byte template destination progression relates to the separate `20h`-byte service-record arrays at `DD4Dh` and `DD0Dh`.
- Initialization of +0Eh/+0Fh (the live VDP address state), including whether it is initialized by later services.
- Exact selector (+01) semantics and how each stream cursor maps to event bytes and VRAM output.

## 7. Destination stride and service-array discrepancy

The byte sequence at `535Fh..5390h` resolves the per-entry destination progression:

```z80
535F 08          EX AF,AF'
5360 60          LD H,B
5361 69          LD L,C
5362 46          LD B,(HL)       ; template count
5363 23          INC HL
5364 C5          PUSH BC
5365 E5          PUSH HL
5366 DD E1       POP IX          ; IX = source record
5368 01 09 00    LD BC,0009h
536B ED B0       LDIR            ; DE += 9
536D 3E 20       LD A,20h
536F 12          LD (DE),A
5370 13          INC DE
5371 3E 01       LD A,01h
5373 12          LD (DE),A
5374 13          INC DE
5375 AF          XOR A
5376 12          LD (DE),A
5377 13          INC DE
5378 12          LD (DE),A
5379 13          INC DE
537A 12          LD (DE),A
537B 13          INC DE
537C E5          PUSH HL
537D 21 12 00    LD HL,0012h
5380 19          ADD HL,DE
5381 EB          EX DE,HL       ; DE = current DE + 12h
5382 E1          POP HL
5383 13          INC DE
...
5385 08          EX AF,AF'
5387 C4 E3 54    CALL NZ,54E3h
538A CC 4C 5A    CALL Z,5A4Ch
538D F1          POP AF
538E 08          EX AF,AF'
538F C1          POP BC
5390 10 D4       DJNZ 5366
```

There are five appended byte writes after the nine-byte LDIR. Their five `INC DE` instructions leave DE at destination start + `0Eh`. The explicit `ADD HL,0012h / EX DE,HL` then advances it to start + `20h`; the following `INC DE` makes the next iteration's destination start + `21h`. Thus the exact template-copy destination stride is **21h bytes**.

The helpers do not change this result. `54E3h` reads IX+01/+07/+08 and writes ports F0/F1; `5A4Ch` reads IX+08/+01 and writes port 7F. Neither writes DE or performs an indirect memory operation through DE.

This is close to, but not identical with, the service loops' `20h`-byte stride. The first template entry is copied at the supplied DE base (for example DD4Dh), while the next begins at base +21h. The service loop checks DD4D, DD6D, DD8D, DDAD, DDCD, DDED. The one-byte offset divergence remains unexplained and must be resolved before claiming that this template loop directly initializes those service records.

## 8. Reproduction bytes

```python
assert rom[0x51D2:0x51FF] == bytes.fromhex(
    "3A 02 DD CB 7F CA 5E 58 FE 97 D2 5E 58 D6 81 F8 4F "
    "06 00 21 2A 52 3A 00 DD B7 28 03 21 80 52 09 09 4E "
    "23 46 11 29 00 19 7E 23 66 6F E9"
)
assert rom[0x535F:0x536C] == bytes.fromhex(
    "08 60 69 46 23 C5 E5 DD E1 01 09 00 ED"
)
assert rom[0x5D04:0x5D29] == bytes.fromhex(
    "04 80 80 02 B3 4B F0 01 05 02 80 A0 02 49 4C F0 00 "
    "02 03 80 C0 02 E5 4C F0 00 03 04 80 E0 02 81 4D F0 00 04 05"
)
```


## 9. Correction — FE event caller and 5D04h record bytes (2026-11-19)

The follow-up [FE event dispatch caller report](FE_EVENT_DISPATCH_CALLER_2026-11-19.md) establishes that both DD00 service configurations converge on the special record at DDADh, and both parser paths load DE from IX+03h/+04h before reading the event byte. After FEh is read and DE incremented, the handler at 569Ah uses (DE) as the DD02h selector when DD01h is nonzero.

A direct re-read of the SHA-256-verified ROM also corrects the fourth 5D04h stream cursor to 5B7Fh (not 4D81h), record 2 +07/+08 to 05h/04h, and record 3 +05..+08 to zero. The corrected four-record byte table in section 3 supersedes the earlier values.


## 10. Runtime correction — template/service stride (2026-11-19)

This section supersedes the 0x21-byte stride conclusions in sections 2, 6 and 7 above. The previous static arithmetic treated the final trailer write as though DE had advanced beyond it. Live Gearsystem single-stepping and the corrected simulator establish a net stride of 0x20 bytes, matching the service-record arrays.

After the nine-byte LDIR, DE is at record base +09h. The copier writes trailer bytes at +09h, +0Ah, +0Bh, +0Ch and +0Dh. It executes only four INC DE instructions between those five writes, so DE remains at base +0Dh at 537Bh. The subsequent ADD HL,0012h advances it to base +1Fh; the final INC DE advances it to base +20h.

Runtime evidence is documented in DDAD_CURSOR_INITIALIZATION_2026-11-19.md: the sixth family-B template record at ROM 5CFBh is copied to RAM DDADh, and the next destination is DDCDh. The corrected simulator tools/analyze_ddad_cursor_layout.py uses de += 0x20 and places the final selector-81 record at DDADh in both table families.

The old 0x21-stride interpretation is withdrawn. The template-copy records and the service records are aligned at 0x20-byte intervals for the observed setup.
