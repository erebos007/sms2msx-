# Penguin Land — event template selection and record initialization (2026-11-19)

## Provenance

- ROM: Penguin Land (USA/Europe), 131,072 bytes.
- SHA-256: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- Method: local byte-level inspection of the original ROM.
- No emulator, hardware or GitHub Actions run was performed.

## 1. Selector and paired tables

The selector routine begins at `51D0h`. It reads `DD02h`, accepts values in the range `81h..97h`, subtracts `81h), and uses the result as a zero-based index. `DD00h) selects one of two table families:

- family A base: `522Ah`
- family B base: `5280h`

Each family is a pair of parallel word tables. The first table contains a template pointer; the second table begins at base + `2Bh` and contains a setup-routine pointer for the same selector index. The routine loads the template pointer into BC, computes the corresponding second-table slot, loads that word into HL and jumps through HL.

This paired-table interpretation is supported by the exact instruction sequence at `51E2h..51FEh`:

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
19          ADD HL,DE       ; parallel table slot (+2Bh from base)
7E          LD A,(HL)
23          INC HL
66          LD H,(HL)
6F          LD L,A          ; HL = setup routine
E9          JP (HL)
```

The two pointer tables therefore must not be interpreted as one flat pointer list. The selector chooses both a ROM template and a setup routine.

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

The shared tail writes additional fields after each nine-byte copy and invokes one of two helper paths (`54E3h` or `5A4Ch`) depending on the alternate AF flags. The exact final record stride and the effects of those helpers are not yet assigned: both helpers can alter register state, so the apparent DE arithmetic in the common tail must be traced through them before asserting a destination stride.

## 3. Example template at 5D04h

The first pointer in family A is `5D04h`. Its bytes are:

```text
5D04: 04
5D05: 80 80 02 B3 4B F0 01 05 02
5D0E: 80 A0 02 49 4C F0 00 02 03
5D17: 80 C0 02 E5 4C F0 00 03 04
5D20: 80 E0 02 81 4D F0 00 04 05
```

The count byte is `04h`; the following data divides exactly into four nine-byte records. Their offsets within each record are:

| Offset | Record 0 | Record 1 | Record 2 | Record 3 |
|---|---:|---:|---:|---:|
| +00 | 80 | 80 | 80 | 80 |
| +01 | 80 | A0 | C0 | E0 |
| +02 | 02 | 02 | 02 | 02 |
| +03/+04 | 4BB3 | 4C49 | 4CE5 | 4D81 |
| +05 | F0 | F0 | F0 | F0 |
| +06 | 01 | 00 | 00 | 00 |
| +07 | 05 | 02 | 03 | 04 |
| +08 | 02 | 03 | 04 | 05 |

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
- `DD02h` selects an index in `81h..97h`; `DD00h` selects one of two paired pointer-table families.
- Each selector maps to both a ROM template pointer and a setup-routine pointer.
- `535Fh` is a shared template-copy entry. It reads a count byte and copies nine bytes per iteration in its common path.
- `5D04h` is a four-record template whose +03/+04 words are `4BB3h`, `4C49h`, `4CE5h`, `4D81h`.
- `5D04h` record +01 values are `80h/A0h/C0h/E0h`; +05 is `F0h).

**Still open**
- Exact selector (+01) semantics and interpretation of the six-entry `5CCDh` family fields.
- Exact final destination stride and the register effects of `54E3h` and `5A4Ch`.
- Initialization of +0Eh/+0Fh (the live VDP address state), including whether it is initialized by the helpers or subsequent event service.
- Exact selector (+01) semantics and how each stream cursor maps to event bytes and VRAM output.

## 7. Reproduction bytes

```python
assert rom[0x51D0:0x51FF] == bytes.fromhex(
    "3A 02 DD CB 7F CA 5E 58 FE 97 D2 5E 58 D6 81 F8 4F "
    "06 00 21 2A 52 3A 00 DD B7 28 03 21 80 52 09 09 4E "
    "23 46 11 29 00 19 7E 23 66 6F E9"
)
assert rom[0x535F:0x536B] == bytes.fromhex(
    "08 60 69 46 23 C5 E5 DD E1 01 09 00 ED"
)
assert rom[0x5D04:0x5D29] == bytes.fromhex(
    "04 80 80 02 B3 4B F0 01 05 02 80 A0 02 49 4C F0 00 "
    "02 03 80 C0 02 E5 4C F0 00 03 04 80 E0 02 81 4D F0 00 04 05"
)
```
